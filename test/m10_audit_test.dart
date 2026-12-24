import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/sound.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/finale/finale_draw.dart';
import 'package:game/src/games/finale/finale_page.dart';
import 'package:game/src/games/finale/finale_scene.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/finale_text.dart';
import 'package:game/src/games/finale/paint_flat.dart';
import 'package:game/src/games/finale/stage_omok.dart';
import 'package:game/src/l10n/app_localizations.dart';
import 'package:game/src/theme/game_colors.dart';
import 'package:game/src/widgets/game_scaffold.dart';

import 'finale_page_test.dart' as fi;
import 'm8_audit_test.dart' as m8;
import 'm9_stage_audit_test.dart' show Probe;
import 'support/fake_sound.dart';
import 'support/finale_bots.dart';
import 'support/harness.dart';

/// M10 검정(Unknown 오목: 밀려나면 탈락). 만든 쪽과 따로 썼다.
///
/// '확인' 하나 = 한 가지 물음 × 한 가지 상황. 통과한 것만 센다. 같은 판을
/// 흘리며 걸음마다 되풀이한 물음은 판마다 한 번만 센다.
/// '검정에서 찾아 고친 문제' 묶음은 고치기 전에는 실패했다.
final Map<String, int> views = {};

void saw(String what, [int n = 1]) => views[what] = (views[what] ?? 0) + n;

const _laps = [1, 2, 3, 4, 5];

bool onBoard(double x, double y, [double gap = 0]) =>
    x >= OmokStage.left + gap &&
    x <= OmokStage.right - gap &&
    y >= OmokStage.top + gap &&
    y <= OmokStage.bottom - gap;

/// 돌을 [stones]만 놓은 판. 기본은 연습이 막 끝난 때.
OmokStage board(
  List<(double, double)> stones, {
  int lap = 1,
  double x = 196.5,
  double y = 480,
  double time = graceSeconds + 0.1,
  double? tilt,
  int seed = 3,
}) => OmokStage(lap: lap, random: Random(seed))
  ..time = time
  ..stones.clear()
  ..stones.addAll([for (final (a, b) in stones) SlideStone(a, b)..age = 1])
  ..x = x
  ..y = y
  ..tiltX = tilt == null ? 0 : cos(tilt)
  ..tiltY = tilt == null ? 0 : sin(tilt);

/// 새 돌이 놓이지 않게 하며 [seconds]초 흘린다.
void run(OmokStage s, double seconds, {bool Function()? stop}) {
  final end = s.time + seconds;
  while (s.isPlaying && s.time < end && !(stop?.call() ?? false)) {
    s.targets.clear();
    s.tick(stepSeconds);
  }
}

/// 첫 돌이 [left]초 뒤에 달려들게 한다.
void hunt(OmokStage s, [double left = OmokStage.aimTime]) =>
    s.threat = StoneAim(s.stones.first, left)
      ..x = s.x
      ..y = s.y;

/// 지금 모습 그대로 베낀 판. '이때 이렇게 했다면'을 여러 번 해 본다.
OmokStage copy(OmokStage o) {
  final s = OmokStage(lap: o.lap, random: Random(1))
    ..time = o.time
    ..knocked = o.knocked
    ..x = o.x
    ..y = o.y
    ..vx = o.vx
    ..vy = o.vy
    ..tiltX = o.tiltX
    ..tiltY = o.tiltY
    ..stones.clear();
  final t = o.threat;
  for (final a in o.stones) {
    if (a.out != null) continue;
    final b = SlideStone(a.x, a.y)
      ..vx = a.vx
      ..vy = a.vy
      ..age = a.age
      ..charging = a.charging;
    s.stones.add(b);
    if (a == t?.stone) {
      s.threat = StoneAim(b, t!.left)
        ..x = t.x
        ..y = t.y;
    }
  }
  s.targets.addAll([for (final a in o.targets) StoneTarget(a.x, a.y, a.left)]);
  return s;
}

/// [push]만큼 당겼다 놓으면(없으면 가만히) 떨어지지 않고 넘기는지.
bool survives(OmokStage at, [(double, double)? push]) {
  final s = copy(at);
  if (push != null) s.launch(push);
  for (var i = 0; i < 216 && s.isPlaying; i++) {
    s.tick(stepSeconds);
  }
  return !s.fell;
}

/// 살 수 있는 당김 하나. 없으면 null.
(double, double)? wayOut(OmokStage at) {
  for (final p in const [50.0, 30.0, 75.0, 110.0]) {
    for (var q = 0; q < 24; q++) {
      final push = (cos(q * pi / 12) * p, sin(q * pi / 12) * p);
      if (survives(at, push)) return push;
    }
  }
  return null;
}

/// 빨간 선과 원만 모으는 도화지.
class RedProbe extends Probe {
  final List<(Offset, Offset)> lines = [];

  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #drawLine) {
      final a = i.positionalArguments;
      if ((a[2] as Paint).color.toARGB32() == GameColors.red.toARGB32()) {
        lines.add((a[0] as Offset, a[1] as Offset));
      }
    }
    return super.noSuchMethod(i);
  }
}

const _view = Rect.fromLTWH(0, 0, worldW, worldH);

RedProbe painted(OmokStage s) {
  final p = RedProbe();
  paintOmok(FinaleDraw(p, _view), s);
  return p;
}

/// 소리를 적으며 오목 스테이지를 연다.
Future<(FinalePageState, MemoryStorage, FakeSoundPlayer)> open(
  WidgetTester t,
  int lap, {
  int fails = 0,
  Size size = const Size(393, 852),
  double textScale = 1,
  Locale locale = const Locale('ko'),
}) async {
  final storage = MemoryStorage({
    'save.finale': fi.saveAt(lap, StageId.omok, fails: fails),
  });
  final sound = FakeSoundPlayer();
  await pumpGameApp(
    t,
    storage: storage,
    games: fi.seeded(),
    sound: sound,
    locale: locale,
    textScale: textScale,
  );
  t.view.physicalSize = size * 3;
  await t.pumpAndSettle();
  final start = find.byKey(const ValueKey('home-start-finale'));
  await t.ensureVisible(start);
  await t.tap(start);
  await fi.frames(t, 30);
  return (fi.pageOf(t), storage, sound);
}

/// [open]한 뒤 [a] 방향으로 날려 떨어뜨린다.
Future<(FinalePageState, MemoryStorage, FakeSoundPlayer)> fallen(
  WidgetTester t,
  int lap, {
  double a = 0,
  int fails = 0,
}) async {
  final got = await open(t, lap, fails: fails);
  final s = got.$1.stage as OmokStage;
  s
    ..time = graceSeconds + 1
    ..stones.clear()
    ..targets.clear();
  got.$3.take();
  s.launch((-cos(a) * 120, -sin(a) * 120));
  for (var i = 0; i < 200 && s.isPlaying; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
  expect(s.fell, isTrue);
  return got;
}

void lifecycle(WidgetTester t, List<AppLifecycleState> states) {
  for (final a in states) {
    t.binding.handleAppLifecycleStateChanged(a);
  }
}

void main() {
  group('① 연습 5초', () {
    test('어느 쪽으로 날아가도 떨어지지 않는다: 3바퀴 × 5자리 × 24방향', () {
      for (final lap in _laps) {
        for (final (x, y) in const [
          (196.5, 485.0),
          (50.0, 190.0),
          (343.0, 190.0),
          (50.0, 784.0),
          (343.0, 784.0),
        ]) {
          for (var q = 0; q < 24; q++) {
            final a = q * pi / 12;
            final s = board(const [], lap: lap, x: x, y: y, time: 0);
            s.launch((cos(a) * 120, sin(a) * 120));
            run(s, 3);
            final why = '$lap ($x,$y) $q';
            expect(s.isPlaying && !s.fell, isTrue, reason: why);
            expect(onBoard(s.x, s.y, 18.9), isTrue, reason: why);
            expect(s.vx == 0 && s.vy == 0, isTrue, reason: why);
            saw('연습: 튕기고 멈춤');
          }
        }
      }
    });

    test('가장자리에서 맞아도 연습 중에는 떨어지지 않는다', () {
      for (final lap in _laps) {
        for (var q = 0; q < 16; q++) {
          final a = q * pi / 8;
          // 가운데 쪽에서 가장자리 쪽으로 미는 돌.
          final hx = clampD(196.5 + cos(a) * 400, 49, 344);
          final hy = clampD(485 + sin(a) * 600, 185, 785);
          final d = sqrt(pow(196.5 - hx, 2) + pow(485 - hy, 2));
          final s = board(
            [(hx + (196.5 - hx) / d * 100, hy + (485 - hy) / d * 100)],
            lap: lap,
            x: hx,
            y: hy,
            time: 1,
          );
          hunt(s, 0.3);
          var hit = false;
          run(
            s,
            2,
            stop: () {
              hit |= !s.ready;
              return false;
            },
          );
          expect(hit, isTrue, reason: '$lap $q');
          expect(s.isPlaying && onBoard(s.x, s.y), isTrue, reason: '$lap $q');
          saw('연습: 맞아도 판 위');
        }
      }
    });

    test('연습이 끝나는 순간 가장자리 가까이 서 있어도 저절로 떨어지지 않는다', () {
      for (final lap in _laps) {
        for (var q = 0; q < 16; q++) {
          final s = board(
            const [],
            lap: lap,
            x: q < 8 ? 49 : 344,
            y: 185.0 + (q % 8) * 85,
            time: 4.8,
          );
          run(s, 1.5);
          expect(s.isPlaying, isTrue, reason: '$lap $q');
          saw('연습 끝: 가만히 있으면 그대로');
        }
      }
    });
  });

  group('② 보여 준 것과 실제', () {
    test('멈춘 자리에서 쏘기: 3바퀴 × 24방향 × 6세기', () {
      for (final lap in _laps) {
        for (var q = 0; q < 24; q++) {
          for (final p in const [15.0, 30.0, 45.0, 60.0, 90.0, 120.0]) {
            final a = q * pi / 12 + 0.05;
            final s = board(
              const [],
              lap: lap,
              x: 180,
              y: 460,
              tilt: lap == 3 || lap == 5 ? q * 1.3 : null,
            );
            final to = s.landing((cos(a) * p, sin(a) * p));
            s.launch((cos(a) * p, sin(a) * p));
            run(s, 3);
            final why = '$lap $q $p';
            final off = (s.x - to.$1).abs() + (s.y - to.$2).abs();
            // 판을 벗어나는 순간은 걸음 크기만큼 다르다.
            expect(off, lessThan(s.fell ? 20 : 6), reason: why);
            // 가장자리 4픽셀 안에 멈추는 것만 빼면 떨어질지도 맞다.
            if (!onBoard(to.$1, to.$2) || onBoard(to.$1, to.$2, 4)) {
              expect(s.fell, !onBoard(to.$1, to.$2), reason: why);
              saw('쏘기: 떨어질지 맞음');
            }
            saw('쏘기: 멈출 곳 맞음');
          }
        }
      }
    });

    test('맞으면 밀리는 곳과 떨어질 가장자리: 1·2바퀴 × 200가지', () {
      for (final lap in const [1, 2]) {
        final r = Random(lap);
        var n = 0;
        while (n < 200) {
          final hx = 40 + r.nextDouble() * 310, hy = 180 + r.nextDouble() * 610;
          final a = r.nextDouble() * 2 * pi, d = 80 + r.nextDouble() * 320;
          final sx = hx + cos(a) * d, sy = hy + sin(a) * d;
          if (!onBoard(sx, sy, 1)) continue;
          n++;
          final s = board([(sx, sy)], lap: lap, x: hx, y: hy);
          hunt(s);
          final to = s.pushedTo!;
          final edge = s.danger;
          final near = onBoard(to.$1, to.$2) && !onBoard(to.$1, to.$2, 5);
          var hit = false;
          run(
            s,
            3.6,
            stop: () {
              hit |= !s.ready;
              return false;
            },
          );
          final why = '$lap $n';
          expect(hit, isTrue, reason: why);
          expect(
            (s.x - to.$1).abs() + (s.y - to.$2).abs(),
            lessThan(s.fell ? 14 : 6),
            reason: why,
          );
          if (!near) {
            // 넘은 쪽 끝에서 5픽셀 안이면 어느 쪽이든 될 수 있다.
            if (s.fell == (edge != null)) {
              saw('맞기: 위험 표시 맞음');
            } else {
              expect(onBoard(s.x, s.y, 6), isFalse, reason: why);
            }
          }
          saw('맞기: 밀리는 곳 맞음', 2);
        }
      }
    });
  });

  group('③ 노리기·굳기·비키기', () {
    test('굳기 전에는 나를 따라오고, 굳은 뒤에는 그대로', () {
      for (final lap in _laps) {
        for (var q = 0; q < 12; q++) {
          final a = q * pi / 6;
          final s = board([(196.5, 300)], lap: lap, y: 500);
          hunt(s);
          s.launch((cos(a) * 45, sin(a) * 45));
          run(s, 0.5);
          if (s.threat == null) continue; // 그 돌을 쳤다
          expect((s.threat!.x, s.threat!.y), (s.x, s.y));
          run(s, 2, stop: () => s.threat!.left <= OmokStage.lockTime);
          final to = (s.threat!.x, s.threat!.y);
          s.launch((-cos(a) * 45, -sin(a) * 45));
          run(s, 0.3);
          if (s.threat == null) continue;
          expect((s.threat!.x, s.threat!.y), to);
          expect((s.x, s.y), isNot(to));
          saw('굳기: 따라오다 굳음', 3);
        }
      }
    });

    test('먼저 치면 멈춘다: 돌이 나간 것도, 밀린 것도', () {
      for (final lap in _laps) {
        for (var q = 0; q < 24; q++) {
          final a = q * pi / 12;
          final s = board([(196.5 + cos(a) * 90, 480 + sin(a) * 90)], lap: lap);
          hunt(s);
          final st = s.stones.first;
          s.launch((-cos(a) * 80, -sin(a) * 80));
          var charged = false;
          run(
            s,
            1.4,
            stop: () {
              charged |= st.charging;
              return false;
            },
          );
          expect(charged, isFalse, reason: '$lap $q');
          saw('먼저 치면 멈춤');
        }
      }
    });

    test('노리던 돌이 사라지거나 나가도 다음 노리기로 넘어간다', () {
      for (final lap in _laps) {
        for (var q = 0; q < 10; q++) {
          final s = board([(120, 300.0 + q * 10), (280, 320)], lap: lap);
          hunt(s, 0.1 + q * 0.1);
          final st = s.stones.first..out = 0;
          run(s, 0.02);
          expect(s.threat, isNull);
          run(s, 3.4, stop: () => s.threat != null);
          expect(s.threat?.stone, isNot(st));
          expect(s.threat, isNotNull, reason: '$lap $q');
          saw('노리던 돌이 나감', 2);
        }
      }
    });

    test('가만히 있던 주인공은 굳은 뒤 늘 피할 길이 있다(돌 하나, 아무 자리)', () {
      for (final lap in _laps) {
        // 굳자마자 / 0.23초 뒤 늦게 움직인다.
        for (final left in const [0.35, 0.12]) {
          final r = Random(lap * 10);
          var n = 0;
          while (n < 60) {
            final side = r.nextInt(3);
            final hx = side == 0
                ? 31 + r.nextDouble() * 15
                : side == 1
                ? 362 - r.nextDouble() * 15
                : 30 + r.nextDouble() * 333;
            final hy = n % 4 == 0
                ? (r.nextBool() ? 168.0 : 802.0)
                : 166 + r.nextDouble() * 638;
            final a = r.nextDouble() * 2 * pi;
            final d = n % 5 == 0 ? 38.0 : 80 + r.nextDouble() * 300;
            final sx = hx + cos(a) * d, sy = hy + sin(a) * d;
            if (!onBoard(sx, sy, 1)) continue;
            final s = board(
              [(sx, sy)],
              lap: lap,
              x: hx,
              y: hy,
              tilt: lap == 3 || lap == 5 ? r.nextDouble() * 2 * pi : null,
            );
            hunt(s, left);
            if (survives(s)) continue;
            n++;
            expect(
              wayOut(s),
              isNotNull,
              reason: '$lap $left ($hx,$hy) ($sx,$sy)',
            );
            saw('비키기: 돌 하나일 때 길이 있음');
          }
        }
      }
    });

    test('진짜 판(돌이 붐빔)에서도 굳은 순간 피할 길이 있다', () {
      for (final lap in _laps) {
        var early = 0;
        for (var seed = 0; seed < 110; seed++) {
          final s = OmokStage(lap: lap, random: Random(seed));
          final bot = FinaleBot(s, seed);
          var wait = 0.4;
          StoneAim? done;
          while (s.isPlaying && s.time < 40) {
            final t = s.threat;
            if (t != null &&
                t != done &&
                t.left <= 0.25 &&
                s.ready &&
                s.danger != null) {
              done = t;
              if (!survives(s)) {
                if (s.time < 7) early++;
                expect(
                  wayOut(s),
                  isNotNull,
                  reason: '$lap 씨앗 $seed ${s.time} (${s.x},${s.y})',
                );
                saw('비키기: 진짜 판에서 길이 있음');
              }
            }
            wait -= 1 / 60;
            // 짝수 판은 가만히 있고, 홀수 판은 봇이 논다.
            if (seed.isOdd && wait <= 0) wait = bot.act();
            s.tick(1 / 60);
          }
        }
        // ignore: avoid_print
        print('$lap바퀴: 7초 전에 떨어질 뻔한 때 $early번, 모두 피할 수 있음');
      }
    });

    test('밀려나 멈춘 뒤에야 다음 돌이 굳는다', () {
      for (final lap in _laps) {
        for (var seed = 0; seed < 60; seed++) {
          final s = OmokStage(lap: lap, random: Random(seed));
          var bad = false;
          var aims = 0;
          StoneAim? last;
          while (s.isPlaying && s.time < 60) {
            s.tick(1 / 60);
            final t = s.threat;
            if (t != null && t != last) {
              last = t;
              aims++;
            }
            if (t != null && t.left < 0.6 && !s.ready) bad = true;
          }
          expect(bad, isFalse, reason: '$lap $seed');
          expect(aims, greaterThan(0));
          saw('굳기 0.25초 전에는 늘 움직일 수 있음');
        }
      }
    });

    test('달려드는 표시는 꼭 지워진다', () {
      for (final lap in _laps) {
        for (var q = 0; q < 24; q++) {
          final a = q * pi / 12;
          final s = board(
            [(196.5 + cos(a) * 150, 480 + sin(a) * 150)],
            lap: lap,
            tilt: lap == 3 || lap == 5 ? q * 0.7 : null,
          );
          final st = s.stones.first;
          hunt(s, 0.05);
          run(s, 0.2);
          expect(st.charging, isTrue, reason: '$lap $q');
          // 절반은 비켜서 빗나가게 한다.
          if (q.isOdd) s.launch((-sin(a) * 50, cos(a) * 50));
          run(s, 2);
          expect(
            s.stones.any((e) => e.charging && e.out == null),
            isFalse,
            reason: '$lap $q',
          );
          expect(st.charging && s.stones.contains(st), isFalse);
          saw('달려듦: 켜지고 꺼짐', 2);
        }
      }
    });

    test('노릴 때 한 번, 달려들 때 한 번만 알린다', () {
      for (final lap in _laps) {
        for (var k = 0; k < 10; k++) {
          final s = board([(196.5, 250.0 + k * 10)], lap: lap, y: 480);
          s.takeCues();
          run(s, 2.3);
          expect(s.threat, isNotNull);
          final aim = s.takeCues().where((c) => c == StageCue.tap).length;
          expect(aim, 1, reason: '$lap $k');
          run(s, 1.6, stop: () => s.stones.first.charging);
          final go = s.takeCues();
          expect(go.where((c) => c == StageCue.tap), isEmpty);
          expect(go, contains(StageCue.place));
          saw('알림: 노릴 때·달려들 때', 3);
        }
      }
    });
  });

  group('④ 끝나는 길', () {
    test('문이 열리면 문은 통과, 그 옆은 떨어짐. 닫혀 있으면 모두 떨어짐', () {
      for (final lap in _laps) {
        for (var dx = -160; dx <= 160; dx += 8) {
          for (final opened in const [true, false]) {
            final s = board(const [], lap: lap, x: 196.5 + dx, y: 330);
            if (opened) s.knocked = s.goal;
            s.launch((0, 100));
            run(s, 2);
            final through = opened && dx.abs() < 34;
            final why = '$lap $dx $opened';
            expect(
              s.status,
              through ? StageStatus.cleared : StageStatus.failed,
              reason: why,
            );
            expect(s.fell, !through, reason: why);
            saw('위쪽 끝: 문·낭떠러지');
          }
        }
      }
    });

    test('네 귀퉁이에서 어느 쪽으로 나가도 한 번만 떨어진다', () {
      for (final lap in _laps) {
        for (final (cx, cy) in const [
          (32.0, 168.0),
          (361.0, 168.0),
          (32.0, 802.0),
          (361.0, 802.0),
        ]) {
          for (var q = 0; q < 16; q++) {
            final a = q * pi / 8 + 0.1;
            final s = board(const [], lap: lap, x: cx, y: cy);
            // 당김 50이면 약 103픽셀 간다(빠르기² ÷ 1240). 판은 볼록하다.
            final ex = cx + cos(a) * 103, ey = cy + sin(a) * 103;
            final out = !onBoard(ex, ey);
            if (out == onBoard(ex, ey, out ? -4 : 4)) continue;
            s.launch((-cos(a) * 50, -sin(a) * 50));
            run(s, 2);
            expect(s.fell, out, reason: '$lap $cx $cy $q');
            if (out) {
              expect(s.takeCues().where((c) => c == StageCue.danger).length, 1);
              final at = (s.x, s.y);
              s.tick(0.1);
              expect((s.x, s.y), at);
              expect(onBoard(s.x, s.y, -9), isTrue);
            }
            saw('귀퉁이: 떨어지기·버티기');
          }
        }
      }
    });

    test('다섯 개가 이어지면 떨어지지 않아도 끝난다', () {
      for (final lap in _laps) {
        for (final (dx, dy) in const [(1, 0), (0, 1), (1, 1), (1, -1)]) {
          for (var c = 0; c < 5; c++) {
            for (final n in const [4, 5]) {
              final s = board(const [], lap: lap, x: 344, y: 785);
              for (var k = 0; k < n; k++) {
                s.stones.add(
                  SlideStone(
                    OmokStage.px((dx == 0 ? c * 2 : c) + dx * k),
                    OmokStage.py(6 + dy * k),
                  )..age = 1,
                );
              }
              run(s, 0.05);
              final why = '$lap $dx,$dy $c $n';
              if (n == 5) {
                expect(s.status, StageStatus.failed, reason: why);
                expect(s.fell || s.settling, isFalse, reason: why);
                expect(s.line.length, 5, reason: why);
              } else {
                expect(s.isPlaying, isTrue, reason: why);
              }
              saw('다섯 줄: 네 개는 괜찮고 다섯은 끝');
            }
          }
        }
      }
    });

    test('가만히 있으면 모두 진다: 3바퀴 × 100판 × 느리게 3가지', () {
      for (final lap in _laps) {
        for (final pace in const [1.0, 0.88, 0.8]) {
          for (var seed = 1000; seed < 1100; seed++) {
            final s = OmokStage(lap: lap, random: Random(seed))..pace = pace;
            for (var i = 0; i < 90 * 60 && s.isPlaying; i++) {
              s.tick(1 / 60);
            }
            expect(s.status, StageStatus.failed, reason: '$lap $pace $seed');
            expect(s.time, greaterThanOrEqualTo(graceSeconds));
            saw('가만히: 짐');
          }
        }
      }
    });
  });

  test('⑤ 아무렇게나 놀기: 3바퀴 × 150판', () {
    final ends = <String, int>{};
    for (final lap in _laps) {
      for (var seed = 0; seed < 150; seed++) {
        final why = '$lap $seed';
        final r = Random(seed * 7 + lap);
        final s = OmokStage(lap: lap, random: Random(seed))
          ..pace = const [1.0, 0.88, 0.8][seed % 3];
        final gone = <SlideStone>{};
        final charge = <SlideStone, double>{};
        var stuck = 0.0, last = 0.0, open = false;
        double at() => r.nextDouble() * 500 - 50;
        for (var i = 0; i < 2500 && s.isPlaying; i++) {
          // 살살 노는 판과 막 노는 판을 섞는다.
          final power = seed.isEven ? 90.0 : 260.0;
          switch (r.nextInt(40)) {
            case 0:
              s.pointerDown(at(), at());
            case 1 || 2:
              s.pointerMove(
                200 + (r.nextDouble() - 0.5) * power,
                400 + (r.nextDouble() - 0.5) * power,
                0,
                0,
              );
            case 3:
              s.pointerUp(at(), at());
            case 4:
              s.pointerCancel();
            case 5 || 6:
              s.keyDown(StageKey.values[r.nextInt(5)]);
            case 7:
              s.pointerResume(200, 400);
            case 8:
              s.launch((
                (r.nextDouble() - 0.5) * power,
                (r.nextDouble() - 0.5) * power,
              ));
            case 9:
              final before = s.time;
              for (final bad in const [
                0.0,
                -1.0,
                double.nan,
                double.infinity,
              ]) {
                s.tick(bad);
              }
              expect(s.time, before, reason: why);
          }
          s.tick(
            const [0.004, 1 / 120, 1 / 60, 0.033, 0.09, 3.0][r.nextInt(6)],
          );
          final dt = s.time - last;
          last = s.time;
          expect(s.x.isFinite && s.y.isFinite, isTrue, reason: why);
          expect(s.vx.isFinite && s.vy.isFinite, isTrue, reason: why);
          expect(s.angle.isFinite, isTrue, reason: why);
          final p = s.pull;
          if (p != null) {
            expect(sqrt(p.$1 * p.$1 + p.$2 * p.$2), lessThan(120.001));
          }
          stuck = s.ready ? 0 : stuck + dt;
          expect(stuck, lessThan(4), reason: '$why 못 움직임');
          for (final t in s.stones) {
            expect(t.x.isFinite && t.y.isFinite, isTrue, reason: why);
            if (t.out != null) gone.add(t);
            if (t.charging) {
              charge[t] = (charge[t] ?? 0) + dt;
              expect(charge[t], lessThan(3), reason: '$why 달려듦이 안 꺼짐');
            } else {
              charge.remove(t);
            }
          }
          expect(s.knocked, gone.length, reason: '$why 밀어낸 돌 수');
          if (s.isPlaying) {
            expect(onBoard(s.x, s.y), isTrue, reason: why);
            expect(s.fell, isFalse, reason: why);
          }
          open = s.open;
          if (i % 40 == 0 || !s.isPlaying) {
            if (!s.isPlaying) s.after = r.nextDouble();
            final g = painted(s);
            expect(g.bad, isEmpty, reason: '$why $i');
            expect(g.calls, greaterThan(30));
          }
        }
        saw('아무렇게나: 자리·빠르기가 늘 수');
        saw('아무렇게나: 갇히지 않음');
        saw('아무렇게나: 달려듦이 꺼짐');
        saw('아무렇게나: 밀어낸 돌 수가 정확');
        saw('아무렇게나: 그림에 이상한 수 없음');
        final kind = switch (s.status) {
          StageStatus.playing => '계속',
          StageStatus.cleared => '문',
          StageStatus.failed => s.fell ? '떨어짐' : '다섯 줄',
        };
        ends[kind] = (ends[kind] ?? 0) + 1;
        switch (kind) {
          case '문':
            expect(open && (s.x - 196.5).abs() < 34, isTrue, reason: why);
          case '떨어짐':
            expect(onBoard(s.x, s.y), isFalse, reason: why);
            expect(s.time, greaterThanOrEqualTo(graceSeconds), reason: why);
          case '다섯 줄':
            expect(s.line.length, 5, reason: why);
            expect(s.time, greaterThanOrEqualTo(graceSeconds), reason: why);
        }
        saw('아무렇게나: 끝난 까닭이 맞음');
      }
    }
    // ignore: avoid_print
    print('아무렇게나 논 끝: $ends');
    expect(ends.keys, containsAll(['떨어짐', '다섯 줄']));
  });

  group('⑥ 입력', () {
    test('취소하면 날아가지 않고, 움직이는 중에 놓으면 멈춘 뒤 날아간다', () {
      for (final lap in _laps) {
        for (var q = 0; q < 16; q++) {
          final a = q * pi / 8;
          void drag(OmokStage s) => s
            ..pointerDown(200, 400)
            ..pointerMove(200 + cos(a) * 40, 400 + sin(a) * 40, 0, 0);
          var s = board(const [], lap: lap);
          drag(s);
          s
            ..pointerCancel()
            ..pointerUp(0, 0);
          run(s, 0.3);
          expect((s.x, s.y), (196.5, 480.0));
          s = board(const [], lap: lap)..vx = 200;
          drag(s);
          s.pointerUp(0, 0);
          expect(s.vx, 200);
          run(s, 0.6, stop: () => s.vx.abs() + s.vy.abs() > 210);
          expect(s.vx * cos(a) + s.vy * sin(a), lessThan(-250));
          // 놓은 뒤 취소되면 줄 서 있던 것도 사라진다.
          s = board(const [], lap: lap)..vx = 200;
          drag(s);
          s
            ..pointerUp(0, 0)
            ..pointerCancel();
          run(s, 1);
          expect(s.y, closeTo(480, 0.01));
          saw('입력: 취소·줄 서기·줄 취소', 3);
        }
      }
    });

    test('키보드로 겨눈 방향과 보여 준 곳으로 날아간다', () {
      for (final lap in _laps) {
        for (var q = 0; q < 26; q++) {
          final s = board(const [], lap: lap, y: 480);
          for (var i = 0; i < q * 2; i++) {
            s.keyDown(q.isEven ? StageKey.right : StageKey.left);
          }
          for (var i = 0; i < q % 7; i++) {
            s.keyDown(StageKey.down);
          }
          s.keyDown(StageKey.up);
          final aim = s.aim!;
          final to = s.landing(aim);
          s.keyDown(StageKey.action);
          expect(s.aim, isNull, reason: '날아가는 중에는 숨김');
          run(s, 3);
          expect(
            (s.x - to.$1).abs() + (s.y - to.$2).abs(),
            lessThan(s.fell ? 20 : 6),
            reason: '$lap $q',
          );
          saw('키보드: 숨김·겨눈 곳', 2);
        }
      }
    });
  });

  test('⑦ 그림: 떨어지는 방향 × 시간, 바퀴마다', () {
    for (final lap in _laps) {
      for (var q = 0; q < 16; q++) {
        final a = q * pi / 8;
        final s = board(
          [(196.5, 230)],
          lap: lap,
          tilt: lap == 3 || lap == 5 ? a : null,
        );
        s.launch((-cos(a) * 120, -sin(a) * 120));
        run(s, 3);
        if (!s.fell) continue; // 돌에 맞고 멈춘 방향
        for (var k = 0; k <= 8; k++) {
          s.after = k * 0.1;
          final g = painted(s);
          expect(g.bad, isEmpty);
          expect(g.lines, isNotEmpty, reason: '떨어진 쪽 빨간 선');
          expect(s.settling, k < 7);
          saw('그림: 떨어지는 장면');
        }
      }
      // 돌과 거의 겹친 채 노려질 때, 돌이 하나도 없을 때도 그릴 수 있다.
      for (final d in const [0.0, 0.5, 5.0, 37.0, 44.0, 90.0]) {
        final s = board([(196.5 + d, 480)], lap: lap);
        hunt(s);
        expect(painted(s).bad, isEmpty, reason: '$d');
        run(s, 3);
        expect(s.x.isFinite && painted(s).bad.isEmpty, isTrue, reason: '$d');
        saw('그림: 아주 가까운 돌', 2);
      }
    }
  });

  group('⑧ 화면', () {
    for (final lap in _laps) {
      for (final still in const [false, true]) {
        final tag = '$lap바퀴 줄이기 $still';
        testWidgets('$tag: 네 쪽으로 떨어짐 → 기다림 → 다시 하기', (t) async {
          if (still) m8.reduceMotion(t);
          for (final (i, a) in const [0.0, pi / 2, pi, -pi / 2].indexed) {
            final (p, saved, sound) = await fallen(t, lap, a: a, fails: i);
            final s = p.stage;
            expect(p.phase, FinalePhase.failed);
            expect(p.clock.isRunning, isFalse);
            expect(fi.savedState(saved)['fails'], i + 1);
            expect(fi.savedState(saved)['stage'], 'omok');
            final retry = find.byKey(const ValueKey('finale-retry'));
            await m8.flow(t, 500);
            expect(retry, findsNothing);
            expect(p.scene.t, 0);
            var ms = 500;
            while (t.binding.transientCallbackCount > 0 && ms < 4000) {
              await t.pump(const Duration(milliseconds: 16));
              ms += 16;
            }
            expect(ms, inInclusiveRange(1050, 1450), reason: tag);
            expect(retry, findsOneWidget);
            expect(sound.take().where((e) => e == Sfx.caught).length, 1);
            await t.tap(retry);
            await fi.frames(t, 20);
            final again = p.stage as OmokStage;
            expect(identical(again, s), isFalse);
            expect(again.isPlaying && !again.fell, isTrue);
            expect(again.pace, p.run.pace);
            expect(again.after, 0);
            saw('화면: 저장·단추 없음·멈춤·소리 한 번·다시 하기', 6);
            await unmount(t);
          }
        });

        testWidgets('$tag: 떨어지는 도중 나가기·앱 가림', (t) async {
          if (still) m8.reduceMotion(t);
          for (final wait in const [50, 400, 800]) {
            var (p, saved, _) = await fallen(t, lap);
            await m8.flow(t, wait);
            await t.tap(find.byTooltip('뒤로'));
            await t.pumpAndSettle();
            expect(find.byType(FinalePage), findsNothing);
            expect(t.takeException(), isNull);
            expect(fi.savedState(saved)['fails'], 1);
            await unmount(t);
            (p, saved, _) = await fallen(t, lap);
            await m8.flow(t, wait);
            lifecycle(t, const [
              AppLifecycleState.inactive,
              AppLifecycleState.hidden,
              AppLifecycleState.paused,
            ]);
            await t.pump(const Duration(seconds: 3));
            lifecycle(t, const [
              AppLifecycleState.hidden,
              AppLifecycleState.inactive,
              AppLifecycleState.resumed,
            ]);
            await m8.flow(t, 1600);
            expect(t.binding.transientCallbackCount, 0);
            expect(p.phase, FinalePhase.failed);
            await t.tap(find.byKey(const ValueKey('finale-retry')));
            await fi.frames(t, 10);
            expect(p.phase, FinalePhase.play);
            saw('화면: 도중 나가기·앱 가림', 4);
            await unmount(t);
          }
        });
      }

      testWidgets('$lap바퀴: 노리는 중에 멈추면 그대로, 당기던 것은 취소', (t) async {
        final (p, _, _) = await open(t, lap);
        final s = p.stage as OmokStage;
        while (s.threat == null) {
          await t.pump(const Duration(milliseconds: 16));
        }
        final g = await t.startGesture(const Offset(200, 600));
        await g.moveBy(const Offset(0, 60));
        // 둘째 손가락은 첫 손가락의 겨눔을 바꾸지 않는다.
        final before = s.pull;
        final g2 = await t.startGesture(const Offset(100, 500), pointer: 9);
        await g2.moveBy(const Offset(90, 0));
        expect(before, isNotNull);
        expect(s.pull, before);
        await g2.up();
        expect(s.pull, before);
        final pause = t.state<GameScaffoldState>(find.byType(GameScaffold));
        unawaited(pause.openPause());
        await t.pumpAndSettle();
        final left = s.threat!.left;
        expect(s.pull, isNull);
        await t.pump(const Duration(seconds: 3));
        expect(s.threat!.left, left);
        await g.up();
        await t.tap(find.text('계속하기'));
        await fi.frames(t, 30);
        expect((s.x, s.y), (worldW / 2, 600.0));
        expect(s.threat == null || s.threat!.left < left, isTrue);
        saw('화면: 둘째 손가락·일시정지', 6);
        await unmount(t);
      });

      testWidgets('$lap바퀴: 손가락 취소와 진짜 끌기', (t) async {
        final (p, _, _) = await open(t, lap);
        final s = p.stage as OmokStage..stones.clear();
        var g = await t.startGesture(const Offset(200, 600));
        await g.moveBy(const Offset(0, 40));
        await g.cancel();
        await fi.frames(t, 5);
        expect((s.pull, s.y), (null, 600.0));
        g = await t.startGesture(const Offset(200, 600));
        await g.moveBy(const Offset(0, 40));
        await fi.frames(t, 2);
        final to = s.landing(s.pull!);
        await g.up();
        await fi.frames(t, 40);
        expect((s.y - to.$2).abs(), lessThan(6));
        saw('화면: 취소·끌기', 2);
        await unmount(t);
      });

      testWidgets('$lap바퀴: 저장에서 이어 하면 처음부터, 느리기도 이어진다', (t) async {
        for (final fails in const [0, 1, 2, 4, 9]) {
          final (p, saved, _) = await open(t, lap, fails: fails);
          final s = p.stage as OmokStage;
          expect((s.lap, s.knocked, s.fell), (lap, 0, false));
          expect(s.pace, fails >= 4 ? 0.8 : (fails >= 2 ? 0.88 : 1));
          expect(fi.savedState(saved)['fails'], fails);
          jsonDecode(saved.values['save.finale']!);
          saw('화면: 저장 이어 하기', 3);
          await unmount(t);
        }
      });
    }

    for (final size in const [Size(320, 568), Size(375, 667), Size(393, 852)]) {
      for (final lang in const ['ko', 'en']) {
        for (final scale in const [1.0, 1.3, 2.0]) {
          testWidgets('안내 글 ${size.width.round()} $lang $scale배', (t) async {
            for (final lap in _laps) {
              final (p, _, _) = await open(
                t,
                lap,
                size: size,
                textScale: scale,
                locale: Locale(lang),
              );
              final l = await AppLocalizations.delegate.load(Locale(lang));
              final line = find.byKey(const ValueKey('finale-line'));
              expect(
                t.widget<Text>(line).data,
                lap == 1
                    ? l.finaleOmokGuide
                    : stageLapRule(l, StageId.omok, lap),
              );
              final r = t.getRect(line);
              expect(r.left >= 15.9 && r.right <= size.width - 15.9, isTrue);
              // 줄여도 읽을 만한 크기. 테스트 글꼴은 영어 한 글자가 실제의
              // 두 배쯤 넓어, 영어는 반으로 잰다.
              expect(
                r.height,
                greaterThan(lang == 'ko' ? 11 : 7),
                reason: '$r',
              );
              expect(
                (t.renderObject(line) as dynamic).didExceedMaxLines as bool,
                isFalse,
              );
              // 규칙 시트에는 어느 바퀴든 떨어지면 끝난다는 말이 있다.
              final pause = t.state<GameScaffoldState>(
                find.byType(GameScaffold),
              );
              unawaited(pause.openPause());
              await t.pumpAndSettle();
              expect(t.takeException(), isNull);
              // 판 전체(아래 낭떠러지까지)가 화면 안에 있다.
              final header = 48 + 6 + 2 + 9 + 17 * scale;
              final fit = WorldFit.of(size, header);
              expect(fit.dy + 804 * fit.scale, lessThan(size.height));
              expect(fit.dy + 166 * fit.scale, greaterThanOrEqualTo(header));
              expect(p.stage.isPlaying, isTrue);
              saw('안내 글: 글·폭·높이·한 줄·넘침 없음·판', 6);
              await unmount(t);
            }
          });
        }
      }
    }
  });

  group('검정에서 찾아 고친 문제', () {
    test('A. 3바퀴: 판이 기울면 달려드는 돌이 휘는데 빨간 표시는 곧다', () {
      final r = Random(4);
      var n = 0, safe = 0, scared = 0, far = 0;
      while (n < 400) {
        final hx = 40 + r.nextDouble() * 310, hy = 180 + r.nextDouble() * 610;
        final a = r.nextDouble() * 2 * pi, d = 80 + r.nextDouble() * 320;
        final sx = hx + cos(a) * d, sy = hy + sin(a) * d;
        final tilt = r.nextDouble() * 2 * pi;
        if (!onBoard(sx, sy, 1)) continue;
        n++;
        final s = board([(sx, sy)], lap: 3, x: hx, y: hy, tilt: tilt);
        hunt(s);
        final to = s.pushedTo!;
        final danger = s.danger != null;
        run(s, 3.6);
        if (s.fell && !danger) safe++;
        if (!s.fell && danger) scared++;
        final off = (Offset(s.x, s.y) - Offset(to.$1, to.$2)).distance;
        if (!s.fell && !danger && off > 25) far++;
      }
      // ignore: avoid_print
      print('A: $n번 가운데 표시 없이 떨어짐 $safe, 표시했는데 안 떨어짐 $scared, 25px 넘게 다름 $far');
      expect(safe + scared + far, lessThan(n * 0.03));
    });

    test('B. 미끄러지는 중에 당기면 보여 준 곳과 멈추는 곳이 다르다', () {
      final wrong = <String>[];
      for (final v in const [120.0, 200.0, 300.0]) {
        for (var q = 0; q < 12; q++) {
          final a = q * pi / 6;
          final s = board(const [], x: 196.5, y: 480)..vx = v;
          s
            ..pointerDown(200, 400)
            ..pointerMove(200 + cos(a) * 60, 400 + sin(a) * 60, 0, 0);
          final to = s.landing(s.pull!);
          s.pointerUp(0, 0);
          run(s, 3);
          final off = (Offset(s.x, s.y) - Offset(to.$1, to.$2)).distance;
          if (off > 10 && (onBoard(to.$1, to.$2) || !s.fell)) {
            wrong.add(
              '빠르기 $v 방향 $q: ${off.round()}px'
              '${s.fell && onBoard(to.$1, to.$2) ? ' 안전하다더니 떨어짐' : ''}',
            );
          }
        }
      }
      expect(wrong, isEmpty);
    });

    test('C. 열린 문으로 겨누면 떨어진다는 빨간 ×가 없다', () {
      for (final y in const [300.0, 400.0, 500.0]) {
        final s = board(const [], y: y)
          ..knocked = 8
          ..pull = (0, 120);
        final red = painted(s).lines;
        expect(red, isEmpty, reason: '문으로 겨눴는데 빨간 표시($y)');
        s
          ..pull = null
          ..launch((0, 120));
        run(s, 0.05);
        expect(s.danger, isNull, reason: '문으로 나는 중에 빨간 가장자리($y)');
        run(s, 2);
        expect(s.status, StageStatus.cleared);
      }
    });

    test('D. 다섯 개가 이어져도 끝난다는 말이 안내나 규칙에 있다', () async {
      for (final (lang, word) in const [('ko', '다섯'), ('en', 'five')]) {
        final l = await AppLocalizations.delegate.load(ui.Locale(lang));
        for (final lap in _laps) {
          // 규칙 시트에 나오는 글 모두(finale_page.dart의 rules).
          final all = [
            stageGuide(l, StageId.omok),
            stageLapRule(l, StageId.omok, lap) ?? '',
            l.finaleOmokFive,
            l.finaleRule1,
            l.finaleRule3,
          ].join(' ').toLowerCase();
          expect(all, contains(word), reason: '$lang $lap');
        }
      }
    });
  });

  test('센 확인은 3,000가지가 넘는다', () {
    final total = views.values.fold(0, (a, b) => a + b);
    // ignore: avoid_print
    print(
      'M10 확인 수: $total\n'
      '${views.entries.map((e) => '  ${e.key}: ${e.value}').join('\n')}',
    );
    expect(total, greaterThanOrEqualTo(3000));
  });
}
