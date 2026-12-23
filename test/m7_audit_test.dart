import 'dart:convert';
import 'dart:math';
import 'dart:ui' show Picture, PictureRecorder, lerpDouble;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/shooter/shooter_board.dart';
import 'package:game/src/games/shooter/shooter_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'shooter_page_test.dart' show aimAtMe, frames, open, page, saved;
import 'support/harness.dart';
import 'support/shooter_bot.dart';

/// M7 검정: 단계 8 × 조작 방식 5 × 씨앗 8 = 320 상황을 저마다 열한 관점으로 본다
/// (3,520 관점). 관점마다 확인이 하나 이상이고, 수는 끝에서 센다.
/// 화면은 씨앗 24가지로 손가락·키·생명주기를 뒤섞어 다섯 관점을 더 본다(120).
/// 관점 이름과 판정은 만든 쪽 테스트를 베끼지 않고 계획(M7 B·C·F)에서 다시 썼다.
enum Style { still, swipes, corner, top, bot }

const _stages = [1, 2, 3, 5, 8, 11, 15, 40];
const _seeds = 8;

/// 한 판을 조작하는 손. 모든 결정은 씨앗으로만 한다.
class Hand {
  Hand(this.style, this.e, int seed)
    : _r = Random(seed * 7919 + 13),
      _bot = ShooterBot(e, seed: seed);
  final Style style;
  final ShooterEngine e;
  final Random _r;
  final ShooterBot _bot;
  double _dx = 0, _dy = 0;
  int _n = 0;

  /// 한 걸음을 조작하고 시간을 흘린다.
  void step(int ms) {
    _n++;
    switch (style) {
      case Style.still:
        break;
      case Style.swipes:
        if (_n % 12 == 0) {
          _dx = _r.nextDouble() * 12 - 6;
          _dy = _r.nextDouble() * 8 - 4;
        }
        e.moveBy(_dx, _dy);
        if (_r.nextInt(500) == 0) e.bomb();
      case Style.corner:
        e.moveBy(_n ~/ 300 % 2 == 0 ? -6 : 6, 6);
      case Style.top:
        e.moveBy(sin(_n / 40) * 5, -5);
      case Style.bot:
        _bot.tick(ms);
        return;
    }
    e.tick(ms);
  }
}

/// [stage]단계의 대장 5초 앞에서 시작하는 판(대장까지 짧은 시간에 본다).
ShooterEngine begin(int stage, int seed) =>
    ShooterEngine(random: Random(seed * 31 + stage))
      ..stage = stage
      ..stageTime = seed.isEven ? 0 : waveSeconds - 5;

/// 저장에 들어가는 상태 전체를 글자로.
String look(ShooterEngine e) => jsonEncode(e.toJson());

Map<String, Object?> copyJson(ShooterEngine e) =>
    jsonDecode(look(e)) as Map<String, Object?>;

void main() {
  var views = 0;

  void eachCase(
    String name,
    void Function(int stage, Style style, int seed) f,
  ) {
    test('$name (단계 ${_stages.length} × 조작 ${Style.values.length} '
        '× 씨앗 $_seeds)', () {
      for (final stage in _stages) {
        for (final style in Style.values) {
          for (var seed = 0; seed < _seeds; seed++) {
            f(stage, style, seed);
            views++;
          }
        }
      }
    });
  }

  /// 한 판을 [steps]걸음까지. 걸음마다 [each]. 본 걸음 수를 돌려준다.
  int play(
    ShooterEngine e,
    Style style,
    int seed, {
    int steps = 1500,
    void Function(int i)? before,
    void Function(int i)? each,
  }) {
    final hand = Hand(style, e, seed);
    var i = 0;
    for (; i < steps && !e.isOver; i++) {
      before?.call(i);
      // 17·17·16ms = 50ms = 세 걸음. 한 번에 꼭 한 걸음씩 나아간다.
      hand.step(i % 3 == 2 ? 16 : 17);
      each?.call(i);
    }
    return i;
  }

  eachCase('① 값이 늘 말이 된다', (stage, style, seed) {
    final e = begin(stage, seed);
    play(
      e,
      style,
      seed,
      each: (i) {
        final why = '$stage ${style.name} $seed $i';
        expect(e.x >= playerMarginX && e.x <= skyW - playerMarginX, isTrue);
        expect(e.y >= playerMarginY && e.y <= skyH - playerMarginY, isTrue);
        expect(e.isOver, e.planes == 0, reason: why);
        expect(e.planes >= 0 && e.planes <= 3, isTrue, reason: why);
        expect(e.bombs >= 0 && e.bombs <= 9, isTrue, reason: why);
        expect(e.power >= 1 && e.power <= 3, isTrue, reason: why);
        expect(e.safe >= 0 && e.safe <= hurtSafe, isTrue, reason: why);
        expect(e.foes.length, lessThanOrEqualTo(60), reason: why);
        expect(e.items.length, lessThanOrEqualTo(20), reason: why);
        expect(e.bullets.length, lessThanOrEqualTo(200), reason: why);
        // 화면 밖에 쌓이지 않는다.
        expect(e.shots.length, lessThan(40), reason: why);
        expect(e.fading.length, lessThan(30), reason: why);
        for (final f in e.foes) {
          expect(f.x > -40 && f.x < skyW + 40, isTrue, reason: '$why ${f.x}');
          expect(f.hp > 0 && f.hp <= f.maxHp, isTrue, reason: why);
        }
      },
    );
  });

  eachCase('② 언제 저장해도 그대로 되살아난다', (stage, style, seed) {
    final e = begin(stage, seed);
    var seen = 0;
    play(
      e,
      style,
      seed,
      each: (i) {
        if (i % 97 != 0 || e.isOver) return;
        seen++;
        final back = ShooterEngine.fromJson(copyJson(e), random: Random(0));
        expect(back, isNotNull, reason: '$stage ${style.name} $seed $i');
        expect(back!.safe, max(resumeSafe, copyJson(e)['safe']! as num));
        expect(back.takeEvents(), isEmpty);
        back.safe = e.safe;
        expect(look(back), look(e));
      },
    );
    expect(seen, greaterThan(0));
  });

  eachCase('③ 저장 한 곳이 망가지면 버리거나, 읽었으면 멀쩡히 논다', (stage, style, seed) {
    final e = begin(stage, seed);
    play(e, style, seed, steps: 100 + seed * 40);
    if (e.isOver) e.planes = 1;
    final r = Random(seed + stage * 100);
    const bads = [null, -1, 0, 1, 7, 1e9, -1e9, 0.5, 'x', true, <int>[], {}];
    for (var n = 0; n < 24; n++) {
      final json = copyJson(e);
      final bad = bads[r.nextInt(bads.length)];
      // 바깥 값, 적의 값, 총알의 값 가운데 하나를 바꾼다.
      final foes = json['foes']! as List;
      final bullets = json['bullets']! as List;
      switch (r.nextInt(3)) {
        case 1 when foes.isNotEmpty:
          final f = foes[r.nextInt(foes.length)] as Map;
          f[f.keys.elementAt(r.nextInt(f.length))] = bad;
        case 2 when bullets.isNotEmpty:
          (bullets[r.nextInt(bullets.length)] as List)[r.nextInt(4)] = bad;
        default:
          json[json.keys.elementAt(r.nextInt(json.length))] = bad;
      }
      final back = ShooterEngine.fromJson(json, random: Random(1));
      if (back == null) continue;
      for (var i = 0; i < 60 && !back.isOver; i++) {
        back.tick(33);
      }
      expect(back.score, inInclusiveRange(0, maxShooterScore));
      expect(back.planes, inInclusiveRange(0, maxPlanes));
      expect(
        back.isOver ||
            ShooterEngine.fromJson(copyJson(back), random: Random(1)) != null,
        isTrue,
        reason: '$stage ${style.name} $seed: 읽은 판을 다시 저장하지 못함 $bad',
      );
    }
  });

  eachCase('④ 같은 씨앗·같은 손이면 같은 판', (stage, style, seed) {
    String once() {
      final e = begin(stage, seed);
      final out = StringBuffer();
      play(e, style, seed, each: (i) => i % 300 == 0 ? out.write(look(e)) : 0);
      return '$out${look(e)}';
    }

    expect(once(), once());
  });

  eachCase('⑤ 프레임을 어떻게 나눠도 같은 판', (stage, style, seed) {
    // 0.1초마다 한 번 움직이고, 그사이 시간을 두 가지로 나눠 흘린다.
    final a = begin(stage, seed), b = begin(stage, seed);
    final r = Random(seed), cut = Random(seed + 99);
    for (var i = 0; i < 250; i++) {
      final dx = style == Style.still ? 0.0 : r.nextDouble() * 80 - 40;
      final dy = style == Style.top ? -20.0 : r.nextDouble() * 40 - 20;
      final bomb = style == Style.swipes && r.nextInt(60) == 0;
      for (final e in [a, b]) {
        e.moveBy(dx, dy);
        if (bomb) e.bomb();
      }
      a.tick(100);
      for (var left = 100; left > 0;) {
        final ms = min(left, 1 + cut.nextInt(style.index * 8 + 9));
        b.tick(ms);
        left -= ms;
      }
      if (i % 50 == 0) expect(look(a), look(b));
    }
    expect(look(a), look(b));
    expect(a.takeEvents(), b.takeEvents());
  });

  eachCase('⑥ 맞으면 꼭 1대·한 줄만 줄고, 2초 안에는 다시 안 맞는다', (stage, style, seed) {
    final e = begin(stage, seed)..power = 1 + seed % 3;
    var planes = e.planes, power = e.power, last = -1000;
    play(
      e,
      style,
      seed,
      each: (i) {
        final events = e.takeEvents();
        final hits = events.where(
          (v) => v == ShooterEvent.hurt || v == ShooterEvent.over,
        );
        final items = events.where((v) => v == ShooterEvent.item).length;
        expect(hits.length, lessThan(2));
        expect(planes - e.planes, hits.length);
        final grown = min(3, power + items);
        expect(e.power, hits.isEmpty ? grown : max(1, grown - 1));
        if (hits.isNotEmpty) {
          // 2초 = 120걸음.
          expect(i - last, greaterThanOrEqualTo(120));
          last = i;
          expect(e.safe, hurtSafe);
          for (final b in e.bullets) {
            expect(Offset(b.x - e.x, b.y - e.y).distance, greaterThan(89.9));
          }
        }
        planes = e.planes;
        power = e.power;
      },
    );
  });

  eachCase('⑦ 대장: 45초 뒤 혼자 나오고 시계가 멈추며, 이겨야만 다음 단계', (stage, style, seed) {
    final e = begin(stage, seed);
    var was = e.boss, at = e.stage, bombs = e.bombs, bullets = 0;
    var time = e.stageTime;
    play(
      e,
      style,
      seed,
      steps: 2400,
      before: (_) => e.safe = max(e.safe, seed % 3 == 0 ? 0.5 : 0),
      each: (i) {
        final now = e.boss;
        final events = e.takeEvents();
        if (now != null) {
          expect(e.foes, hasLength(1), reason: '대장 곁에 다른 적이 없다');
          expect(e.stageTime, greaterThanOrEqualTo(waveSeconds));
          if (was != null) expect(e.stageTime, time, reason: '시계가 멈춘다');
          expect(now.maxHp, 140 + 25 * (min(e.stage, 15) - 1));
        }
        expect(
          events.contains(ShooterEvent.bossIn),
          was == null && now != null,
        );
        if (e.stage != at) {
          expect(was, isNotNull);
          expect([now, e.stage, e.stageTime], [null, at + 1, 0]);
          expect(events, contains(ShooterEvent.stageUp));
          expect(bullets == 0 || e.bullets.isEmpty, isTrue);
          final used = events.where((v) => v == ShooterEvent.bomb).length;
          expect(e.bombs, min(9, bombs - used + 1));
        } else if (was != null && !e.isOver) {
          expect(now, same(was), reason: '이기기 전에는 사라지지 않는다');
        }
        was = now;
        at = e.stage;
        bombs = e.bombs;
        time = e.stageTime;
        bullets = e.bullets.length;
      },
    );
  });

  eachCase('⑧ 점수 장부: 떨어뜨린 적과 +로만 오른다', (stage, style, seed) {
    final e = begin(stage, seed)
      ..power = 3
      ..safe = 0;
    var alive = List.of(e.foes), score = e.score, power = e.power;
    var gunners = 0, drops = 0, plus = List.of(e.items);
    play(
      e,
      style,
      seed,
      before: (_) => e.safe = max(e.safe, seed.isEven ? 0.5 : 0),
      each: (i) {
        var want = 0;
        // 방금(나이 0) 사라지기 시작한 그림 = 이 걸음에 떨어뜨린 적.
        final downs = e.fading.where((f) => f.age == 0).toList();
        // 있던 적이 없어졌으면 떨어뜨렸거나 아래로 나간 것뿐이다.
        final now = e.foes.toSet();
        final gone = alive.where((f) => !now.contains(f) && f.y <= skyH + 30);
        expect(gone.length, lessThanOrEqualTo(downs.length));
        for (final f in downs) {
          want += switch (f.kind) {
            FoeKind.small => 50,
            FoeKind.gunner => 200,
            FoeKind.boss => 1000 * min(9, e.stage - 1),
          };
          if (f.kind == FoeKind.gunner) gunners++;
        }
        final events = e.takeEvents();
        final items = events.where((v) => v == ShooterEvent.item).length;
        // 3줄일 때 먹은 +만 300점.
        want += max(0, items - (3 - power)) * 300;
        expect(e.score - score, want, reason: '$stage ${style.name} $seed $i');
        // 새로 나온 + = 지금 있는 것 + 먹은 것 + 아래로 나간 것 - 있던 것.
        final fell = plus.where((p) => p.y > skyH + 16).length;
        drops += e.items.length + items + fell - plus.length;
        plus = List.of(e.items);
        score = e.score;
        power = e.power;
        alive = List.of(e.foes);
      },
    );
    expect(e.gunnersDown, gunners % 2);
    expect(drops, gunners ~/ 2);
  });

  eachCase('⑨ 충돌을 따로 만든 간단한 구현과 견준다', (stage, style, seed) {
    // 판을 놀다가 만난 상태에 물체를 바싹 붙여 놓고 한 걸음만 나아간다.
    final e = begin(stage, seed);
    play(e, style, seed, steps: 60 + seed * 60);
    final r = Random(stage * 1000 + seed * 10 + style.index);
    for (var n = 0; n < 30; n++) {
      final json = copyJson(e)
        ..['planes'] = 1 + r.nextInt(3)
        ..['spawn'] = 5
        ..['time'] = 0
        ..['score'] = 0;
      final t = ShooterEngine.fromJson(json, random: Random(1))!;
      t.safe = n % 5 == 0 ? 1 : 0;
      double near(double v, double by) => v + (r.nextDouble() * 2 - 1) * by;
      t
        ..foes.removeWhere((f) => f.kind == FoeKind.boss)
        ..foes.addAll([
          for (var k = 0; k < 2; k++)
            _foe(
              FoeKind.values[r.nextInt(2)],
              near(t.x, 60),
              near(t.y - 60, 80),
              hp: 1 + r.nextInt(2),
            ),
          if (n % 3 == 0)
            _foe(FoeKind.boss, near(t.x, 110), near(t.y - 60, 60), hp: 2),
        ])
        ..bullets.add(FoeBullet(near(t.x, 16), near(t.y, 16), 0, 60))
        ..items.add(PowerItem(near(t.x, 50), near(t.y, 50)));
      for (final f in t.foes) {
        f.fireIn = 5;
      }
      for (var k = 0; k < 6; k++) {
        t.shots.add(Shot(near(t.x, 60), near(t.y - 60, 80)));
      }
      final want = _reference(t);
      t.tick(17);
      expect(
        (t.score, t.planes, t.power, t.foes.length, t.shots.length, t.bombs),
        want,
        reason: '$stage ${style.name} $seed $n',
      );
    }
  });

  eachCase('⑩ 피할 길이 늘 있다(아래쪽에서, 0.8초 앞까지)', (stage, style, seed) {
    final e = begin(stage, seed);
    var old = <FoeBullet>{};
    var looked = 0;
    play(
      e,
      style,
      seed,
      each: (i) {
        final fresh = e.bullets.where((b) => !old.contains(b));
        if (e.y >= 300) {
          for (final b in fresh) {
            // 막 나온 총알은 닿기까지 사람이 반응할 시간이 있다.
            final d = Offset(b.x - e.x, b.y - e.y).distance;
            final v = Offset(b.vx, b.vy).distance;
            // 쏘는 적은 나보다 60 위까지만 쏘므로 그만큼 붙은 것은 뺀다.
            if (d > 90) expect(d / v, greaterThan(0.19), reason: '$d $v');
          }
        }
        old = e.bullets.toSet();
        if (i % 20 != 0 || e.safe > 0 || e.y < 300 || e.isOver) return;
        // 코앞까지 가만히 두었거나 스스로 다가간 것은 빼고, 위험이 아직
        // 70 넘게 떨어져 있을 때를 본다.
        final close =
            e.bullets.any((b) => Offset(b.x - e.x, b.y - e.y).distance < 70) ||
            e.foes.any(
              (f) =>
                  (f.x - e.x).abs() < f.kind.halfW + 70 &&
                  (f.y - e.y).abs() < f.kind.halfH + 70,
            );
        if (close) return;
        looked++;
        expect(
          _escape(e),
          isTrue,
          reason: '갇힘: $stage ${style.name} $seed $i ${look(e)}',
        );
      },
    );
    if (style != Style.top) expect(looked, greaterThan(0));
  });

  testWidgets('⑪ 그림: 언제 멈춰도 그려지고, 피해야 할 총알이 다 빨갛게 보인다', (t) async {
    const sizes = [Size(361, 560), Size(200, 310), Size(288, 447)];
    await t.runAsync(() async {
      for (final stage in _stages) {
        for (final style in Style.values) {
          for (var seed = 0; seed < _seeds; seed++) {
            final e = begin(stage, seed);
            play(e, style, seed, steps: 120 + seed * 90);
            final size = sizes[seed % 3];
            final sky = SkyRepaint()..drift = seed * 1234.5;
            final rec = PictureRecorder();
            ShooterBoardPainter(engine: e, sky: sky).paint(Canvas(rec), size);
            final Picture pic = rec.endRecording();
            final w = size.width.round(), h = size.height.round();
            final image = await pic.toImage(w, h);
            final data = (await image.toByteData())!;
            for (final b in e.bullets) {
              // 그림은 엔진의 두 걸음 사이를 이어 그린다.
              final bx = lerpDouble(b.px, b.x, e.blend)!,
                  by = lerpDouble(b.py, b.y, e.blend)!;
              final px = (bx * w / skyW).floor(), py = (by * h / skyH).floor();
              if (px < 2 || py < 2 || px > w - 3 || py > h - 3) continue;
              // 대장 체력 막대 자리는 뺀다.
              if (by < 26) continue;
              final o = (py * w + px) * 4;
              expect(data.getUint8(o), greaterThan(200));
              expect(
                data.getUint8(o + 1),
                lessThan(120),
                reason: '$stage ${style.name} $seed',
              );
            }
            image.dispose();
            pic.dispose();
            sky.dispose();
            views++;
          }
        }
      }
    });
  });

  // ---- 화면: 씨앗마다 손가락·키·앱 가림을 뒤섞는다 ----

  for (var seed = 0; seed < 24; seed++) {
    testWidgets('⑫~⑯ 화면 경쟁 (씨앗 $seed)', (t) async {
      final storage = seed.isEven ? MemoryStorage() : SlowStorage();
      await open(t, storage: storage);
      final r = Random(seed);
      final area = t.getRect(find.byKey(const ValueKey('shooter-sky')));
      final bomb = t.getCenter(find.byKey(const ValueKey('shooter-bomb')));

      // ⑫ 여러 손가락: 폭탄이 아닌, 먼저 닿은 손가락만 운전한다.
      final fingers = <(TestGesture, bool)>[];
      var pointer = 100;
      for (var i = 0; i < 40; i++) {
        final e = page(t).engine
          ..safe = 1
          ..moveBy(skyW / 2 - page(t).engine.x, 400 - page(t).engine.y);
        final x = e.x, bombs = e.bombs;
        switch (r.nextInt(5)) {
          case 0 when fingers.length < 4:
            final at = area.center + Offset(r.nextDouble() * 80 - 40, 30);
            fingers.add((await t.startGesture(at, pointer: pointer++), true));
            expect(e.x, x, reason: '대기만 해서는 움직이지 않는다');
          case 1 when fingers.every((f) => f.$2):
            fingers.add((
              await t.startGesture(bomb, pointer: pointer++),
              false,
            ));
            expect(e.bombs, max(0, bombs - 1));
          case 2 when fingers.isNotEmpty:
            final f = fingers.removeAt(r.nextInt(fingers.length));
            r.nextBool() ? await f.$1.up() : await f.$1.cancel();
            expect(e.x, x, reason: '떼도 튀지 않는다');
          case _ when fingers.isNotEmpty:
            final f = fingers[r.nextInt(fingers.length)];
            final drives = f.$2 && f == fingers.firstWhere((g) => g.$2);
            await f.$1.moveBy(const Offset(10, 0));
            final k = 1.2 * skyW / area.width;
            expect(e.x, closeTo(x + (drives ? 10 * k : 0), 0.01));
        }
        await t.pump(const Duration(milliseconds: 16));
      }
      views++;

      // ⑬ 손가락과 키를 누른 채 앱이 가려지면 그 순간이 저장되고 멈춘다.
      final keys = [
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowDown,
      ];
      final key = keys[r.nextInt(4)];
      page(t).engine
        ..safe = 1
        ..foes.clear();
      await t.sendKeyDownEvent(key);
      await frames(t, 48);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      if (r.nextBool()) {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      }
      final e = page(t).engine;
      final frozen = look(e);
      await t.pump(const Duration(seconds: 2));
      expect(jsonEncode(saved(storage)!['state']), frozen);
      expect(look(e), frozen);
      views++;

      // ⑭ 돌아오면 멈춤 시트. 그동안 무엇을 눌러도 판은 그대로.
      if (t.binding.lifecycleState == AppLifecycleState.hidden) {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      }
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsOneWidget);
      for (final (f, _) in fingers) {
        await f.moveBy(const Offset(20, 20));
      }
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      page(t).bomb();
      expect(look(e), frozen);
      views++;

      // ⑮ 계속하면 다시 흐르되, 예전에 눌린 손가락·키로 혼자 움직이지 않는다.
      if (find.text('잠시 멈췄어요').evaluate().isNotEmpty) {
        await t.tap(find.text('계속하기'));
      }
      final x = e.x, y = e.y;
      e.safe = 2;
      await frames(t, 400);
      expect((e.x, e.y), (x, y));
      expect(look(e), isNot(frozen));
      for (final (f, _) in fingers) {
        await f.up();
      }
      await t.sendKeyUpEvent(key);
      views++;

      // ⑯ 끝나는 프레임에 아무거나 눌러도: 기록 한 번, 저장 없음, 새 판이 돈다.
      e
        ..planes = 1
        ..safe = 0
        ..score = 1000 + seed;
      aimAtMe(e);
      await frames(t, 32);
      expect(page(t).isOver, isTrue);
      final score = e.score;
      switch (seed % 4) {
        case 0:
          await t.sendKeyEvent(LogicalKeyboardKey.keyP);
        case 1:
          await t.tap(find.byTooltip('규칙 보기'), warnIfMissed: false);
        case 2:
          t.binding
            ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
            ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        default:
          await t.tapAt(bomb);
      }
      await t.pumpAndSettle();
      expect(find.text('게임이 끝났어요'), findsOneWidget);
      expect(find.text('잠시 멈췄어요'), findsNothing);
      expect(saved(storage), isNull);
      expect(storage.values['records.shooter'], contains('$score'));
      await t.tap(find.text('다시 하기'));
      await frames(t, 600);
      expect(page(t).engine, isNot(same(e)));
      expect(page(t).engine.stageTime, greaterThan(0.2));
      expect(saved(storage), isNotNull);
      expect(t.takeException(), isNull);
      views++;
      await unmount(t);
    });
  }

  test('본 관점은 3,000가지가 넘는다', () {
    expect(views, greaterThanOrEqualTo(3000));
    // ignore: avoid_print
    print('M7 관점 수: $views');
  });
}

Foe _foe(FoeKind kind, double x, double y, {required int hp}) => Foe(
  kind,
  x,
  y,
  hp: hp,
  maxHp: kind.hp,
  homeX: x,
  // 멈춘 높이가 지금 높이라 제자리에 있다.
  stopY: y,
  fireIn: 5,
);

/// 한 걸음 뒤를 계획 글만 보고 따로 계산한다.
/// (점수, 비행기, 줄 수, 남은 적, 남은 내 총알, 폭탄)
(int, int, int, int, int, int) _reference(ShooterEngine e) {
  const dt = 1 / 60;
  // 되살린 판은 첫 걸음에 총알을 한 번 쏜다.
  final shots = <Offset>[
    for (final s in e.shots) Offset(s.x, s.y - 9),
    for (var i = 0; i < e.power; i++)
      Offset(e.x - (e.power - 1) * 6 + i * 12, e.y - 39),
  ]..removeWhere((s) => s.dy < -10);
  final hard = min(e.stage, 15) - 1;
  final foes = [
    for (final f in e.foes)
      (
        kind: f.kind,
        hp: [f.hp],
        at: switch (f.kind) {
          FoeKind.small => Offset(
            f.homeX + sin((f.age + dt) * 2.4) * f.sway,
            f.y + (125 + hard * 14) * dt,
          ),
          FoeKind.gunner => Offset(
            f.homeX + sin((f.age + dt) * 1.3) * f.sway,
            f.age + dt > 7.5 ? f.y + 2.5 : min(f.stopY, f.y + 110 * dt),
          ),
          FoeKind.boss => Offset(f.homeX, f.y),
        },
      ),
  ]..removeWhere((f) => f.at.dy > skyH + 40);
  final me = Offset(e.x, e.y);
  var score = 0, power = e.power, down = e.gunnersDown, bombs = e.bombs;
  var stage = e.stage, cleared = false;
  final items = [for (final i in e.items) Offset(i.x, i.y + 70 * dt)];
  // 총알 막대(폭 4, 높이 14)와 적의 네모가 닿으면 맞은 것.
  for (final s in List.of(shots)) {
    final hit = foes.where((f) {
      final box = Rect.fromCenter(
        center: f.at,
        width: f.kind.halfW * 2,
        height: f.kind.halfH * 2,
      );
      final bar = Rect.fromCenter(center: s, width: 4, height: 14);
      return f.at.dy >= -f.kind.halfH && box.overlaps(bar);
    }).firstOrNull;
    if (hit == null) continue;
    shots.remove(s);
    if (--hit.hp[0] > 0) continue;
    foes.remove(hit);
    switch (hit.kind) {
      case FoeKind.small:
        score += 50;
      case FoeKind.gunner:
        score += 200;
        if (++down == 2) {
          down = 0;
          items.add(hit.at);
        }
      case FoeKind.boss:
        score += 1000 * min(stage, 9);
        stage++;
        bombs = min(9, bombs + 1);
        cleared = true;
    }
  }
  // 비행기 몸(±22, 26쯤)과 +(26×26)가 닿으면 먹는다.
  for (final i in items) {
    if ((i.dx - me.dx).abs() > 32 || (i.dy - me.dy).abs() > 34) continue;
    power < 3 ? power++ : score += 300;
  }
  final shot =
      !cleared &&
      e.bullets.any(
        (b) => (Offset(b.x + b.vx * dt, b.y + b.vy * dt) - me).distance < 7 + 5,
      );
  final bumped = foes.any((f) {
    final box = Rect.fromCenter(
      center: f.at,
      width: f.kind.halfW * 1.6,
      height: f.kind.halfH * 1.6,
    );
    return box.overlaps(Rect.fromCircle(center: me, radius: 7));
  });
  final hurt = e.safe <= dt && (shot || bumped);
  return (
    score,
    e.planes - (hurt ? 1 : 0),
    hurt ? max(1, power - 1) : power,
    foes.length,
    shots.length,
    bombs,
  );
}

/// 지금 보이는 총알과 적만 보고, 0.8초 동안 맞지 않는 길이 하나라도 있는지
/// 갈 수 있는 자리를 넓혀 가며 찾는다(손 빠르기 초당 260).
bool _escape(ShooterEngine e) {
  const dt = 0.05, step = 13.0;
  final hard = min(e.stage, 15) - 1;
  var here = {(0, 0)};
  Offset at((int, int) c) => Offset(e.x + c.$1 * step, e.y + c.$2 * step);
  for (var t = dt; t < 0.8; t += dt) {
    final bullets = [
      for (final b in e.bullets) Offset(b.x + b.vx * t, b.y + b.vy * t),
    ];
    final foes = [
      for (final f in e.foes)
        Rect.fromCenter(
          center: switch (f.kind) {
            FoeKind.small => Offset(
              f.homeX + sin((f.age + t) * 2.4) * f.sway,
              f.y + (125 + hard * 14) * t,
            ),
            FoeKind.gunner => Offset(
              f.homeX + sin((f.age + t) * 1.3) * f.sway,
              f.age + t > 7.5
                  ? f.y + 150 * min(t, f.age + t - 7.5)
                  : min(f.stopY, f.y + 110 * t),
            ),
            FoeKind.boss => Offset(f.x, min(f.stopY, f.y + 90 * t)),
          },
          width: f.kind.halfW * 1.6 + 14,
          height: f.kind.halfH * 1.6 + 14,
        ),
    ];
    final next = <(int, int)>{};
    for (final c in here) {
      for (var dx = -1; dx <= 1; dx++) {
        for (var dy = -1; dy <= 1; dy++) {
          // 대각선은 초당 260보다 빠르므로 뺀다.
          if (dx != 0 && dy != 0) continue;
          final n = (c.$1 + dx, c.$2 + dy);
          if (next.contains(n)) continue;
          final p = at(n);
          if (n != c &&
              (p.dx < playerMarginX ||
                  p.dx > skyW - playerMarginX ||
                  p.dy < playerMarginY ||
                  p.dy > skyH - playerMarginY)) {
            continue;
          }
          if (bullets.any((b) => (b - p).distance < 12)) continue;
          if (foes.any((f) => f.contains(p))) continue;
          next.add(n);
        }
      }
    }
    if (next.isEmpty) return false;
    here = next;
  }
  return true;
}
