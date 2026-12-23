import 'dart:math';
import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/screen_kick.dart';
import 'package:game/src/games/blocks/blocks_engine.dart';
import 'package:game/src/games/blocks/blocks_motion.dart';
import 'package:game/src/games/finale/finale_run.dart';
import 'package:game/src/games/finale/finale_scene.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/stage_cards.dart';
import 'package:game/src/games/finale/stage_mines.dart';
import 'package:game/src/games/finale/stage_omok.dart';
import 'package:game/src/games/finale/stage_plane.dart';
import 'package:game/src/games/shooter/shooter_engine.dart';
import 'package:game/src/widgets/impact.dart';
import 'package:material_ui/material_ui.dart';

/// 매끄러움·반응·임팩트 검사(2026-12-23 사용자 의견 "뚝뚝 끊기는 느낌",
/// "반응이 살짝 느린 것", "화면도 같이 살짝 움직이면서 임팩트").

/// 실제 화면처럼 조금씩 흔들리는 프레임 간격(마이크로초).
List<int> frameTimes(int hz, int count, {int seed = 1}) {
  final r = Random(seed);
  var last = 0;
  return [
    for (var i = 1; i <= count; i++)
      () {
        final at = (i * 1e6 / hz + (r.nextDouble() - 0.5) * 600).round();
        final dt = at - last;
        last = at;
        return dt;
      }(),
  ];
}

class _Counter extends FinaleStage {
  _Counter() : super(lap: 1);
  int steps = 0;
  @override
  StageId get id => StageId.blocks;
  @override
  double get progress => 0;
  @override
  double get focusY => 0;
  @override
  void step(double dt) => steps++;
}

void main() {
  group('끊김', () {
    for (final hz in const [60, 120]) {
      test('비행기 슈팅: $hz번 화면에서 프레임마다 고르게 움직인다', () {
        final e = ShooterEngine(random: Random(1));
        final b = FoeBullet(30, -5, 0, 200);
        e.bullets.add(b);
        double drawn() => b.py + (b.y - b.py) * e.blend;
        e.tickMicros(40000);
        var before = drawn();
        for (final us in frameTimes(hz, hz)) {
          e.tickMicros(us);
          final now = drawn();
          // 흐른 시간만큼 정확히(0.05px 안) 움직인다.
          expect(now - before, closeTo(200 * us / 1e6, 0.05));
          before = now;
        }
      });

      for (final pace in const [1.0, 0.85]) {
        test('Unknown: $hz번 화면에서 프레임마다 걸음 수가 같다(빠르기 $pace)', () {
          final s = _Counter()..pace = pace;
          final counts = <int>{};
          for (final us in frameTimes(hz, hz * 10)) {
            final before = s.steps;
            s.tick(us / 1e6);
            counts.add(s.steps - before);
          }
          expect(counts, {120 ~/ hz});
          expect(s.time, closeTo(10 * pace, 0.02));
        });
      }
    }

    test('Unknown: 90번·144번 화면에서도 시간이 어긋나지 않는다', () {
      for (final hz in const [50, 75, 90, 144, 165]) {
        final s = _Counter();
        for (final us in frameTimes(hz, hz * 10)) {
          s.tick(us / 1e6);
        }
        expect(s.time, closeTo(10, 0.02), reason: '$hz');
      }
    });
  });

  group('반응', () {
    test('비행기(Unknown): 손가락을 0.17초 안에 90% 따라간다', () {
      final s = PlaneStage(lap: 1, random: Random(1))..steerTo(1, 0);
      s.tick(0.1);
      s.tick(0.07);
      expect(s.x, greaterThan(0.9));
    });

    test('카드: 내려앉기 직전에 누른 것이 버려지지 않는다', () {
      final s = CardsStage(lap: 1, random: Random(1));
      s.hop(s.isRight(0) ? 0 : 1);
      s.tick(1 / 60);
      final right = s.isRight(0) ? 0 : 1;
      s.hop(right); // 막 뛴 참이라 아직 이르다.
      s.tick(0.1);
      s.hop(right);
      expect(s.row, 1);
      s.tick(0.1);
      s.tick(0.05);
      expect(s.row, 2);
    });

    test('카드: 막 뛰자마자 겹쳐 누른 것은 두 번 뛰기가 아니다', () {
      final s = CardsStage(lap: 1, random: Random(1));
      s.hop(s.isRight(0) ? 0 : 1);
      s.hop(0);
      for (var i = 0; i < 30; i++) {
        s.tick(1 / 60);
      }
      expect(s.row, 1);
    });

    test('지뢰: 걸음이 끝나 갈 때 누른 칸으로 이어서 걷는다', () {
      final s = MinesStage(lap: 1, random: Random(2));
      int safe(int r) => [
        for (var l = 0; l < MinesStage.lanes; l++)
          if (s.canStep(l) && !s.isMine(r, l)) l,
      ].first;
      s.walkTo(safe(0));
      s.tick(0.1);
      s.tick(0.05);
      s.walkTo(safe(1));
      expect(s.row, 0);
      s.tick(0.1);
      expect(s.row, 1);
    });

    test('오목: 멈추기 직전에 놓은 당김도 날아간다. 너무 이르면 버린다', () {
      OmokStage sliding(double v) => OmokStage(lap: 1, random: Random(1))
        ..stones.clear()
        ..vy = v;
      for (final (v, flies) in const [(200.0, true), (-800.0, false)]) {
        final s = sliding(v)
          ..pointerDown(200, 500)
          ..pointerMove(200, 600, 0, 100)
          ..pointerUp(200, 600);
        var flew = false;
        for (var i = 0; i < 40; i++) {
          final before = s.vy;
          s.tick(1 / 60);
          // 한 프레임에 위로 확 빨라지면 날아간 것이다.
          if (s.vy < before - 300) flew = true;
        }
        expect(flew, flies, reason: '$v');
      }
    });

    testWidgets('판 끌기는 20px이면 시작되고, 흔들린 누르기는 누르기다', (t) async {
      var tapped = 0, moved = 0.0;
      await t.pumpWidget(
        MaterialApp(
          home: QuickDrag(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tapped++,
              onPanUpdate: (d) => moved += d.delta.dx,
            ),
          ),
        ),
      );
      final g = await t.startGesture(const Offset(200, 200));
      await g.moveBy(const Offset(20, 0));
      await g.moveBy(const Offset(5, 0));
      expect(moved, greaterThan(0));
      await g.up();
      expect(tapped, 0);
      final tap = await t.startGesture(const Offset(200, 200));
      await tap.moveBy(const Offset(15, 0));
      await tap.up();
      expect(tapped, 1);
    });
  });

  group('임팩트', () {
    test('민 만큼 갔다가 0.5초 안에 제자리로 돌아온다', () {
      for (final hz in const [60, 120]) {
        final k = ScreenKick()..push(0, 8);
        var far = 0.0;
        for (var i = 0; i < hz ~/ 2; i++) {
          k.advance(1 / hz);
          far = max(far, k.y);
        }
        expect(far, closeTo(8, 1.3));
        expect(k.moving, isFalse);
      }
    });

    test('아무리 겹쳐 밀어도 정한 거리를 넘지 않는다', () {
      final k = ScreenKick(most: 9);
      final r = Random(3);
      for (var i = 0; i < 2000; i++) {
        if (r.nextInt(3) == 0) {
          k.push(r.nextDouble() * 80 - 40, r.nextDouble() * 80 - 40);
        }
        k.advance(r.nextDouble() * 0.05);
        expect(sqrt(k.x * k.x + k.y * k.y), lessThan(9.01));
      }
    });

    test('카드: 뛸 때와 내려앉을 때 화면을 민다', () {
      final s = CardsStage(lap: 1, random: Random(1));
      s.hop(s.isRight(0) ? 0 : 1);
      expect(s.takeBump().$2, lessThan(0));
      s.tick(0.1);
      s.tick(0.1);
      expect(s.takeBump().$2, greaterThan(0));
      expect(s.takeBump(), (0, 0));
    });

    testWidgets('화면이 밀려도 가장자리가 비지 않는다', (t) async {
      await t.runAsync(() async {
        const size = Size(393, 852);
        final fit = WorldFit.of(size, 120);
        for (final id in StageId.values) {
          for (final (dx, dy) in const [
            (11.0, 0.0),
            (-8.0, 8.0),
            (0.0, -11.0),
          ]) {
            final scene = FinaleScene()..stage = createStage(id, 1, Random(1));
            scene.kick
              ..x = dx
              ..y = dy;
            final rec = PictureRecorder();
            FinalePainter(scene, fit).paint(Canvas(rec), size);
            final pic = rec.endRecording();
            final image = await pic.toImage(393, 852);
            final data = (await image.toByteData())!;
            for (var i = 0; i < 852; i += 3) {
              for (final x in const [0, 392]) {
                expect(
                  data.getUint8((i * 393 + x) * 4 + 3),
                  255,
                  reason: '${id.name} $dx,$dy ($x,$i)',
                );
              }
            }
            image.dispose();
            pic.dispose();
            scene.dispose();
          }
        }
      });
    });

    for (final still in const [false, true]) {
      testWidgets('판 흔들림: 동작 줄이기 $still', (t) async {
        final impact = Impact();
        addTearDown(impact.dispose);
        await t.pumpWidget(
          MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ImpactBox(
                impact: impact,
                child: const SizedBox.expand(key: ValueKey('in')),
              ),
            ),
          ),
        );
        final inner = find.byKey(const ValueKey('in'));
        impact.hit(0, 6);
        var far = 0.0;
        for (var i = 0; i < 8; i++) {
          await t.pump(const Duration(milliseconds: 16));
          far = max(far, t.getTopLeft(inner).dy);
        }
        expect(far, still ? 0 : greaterThan(4));
        await t.pumpAndSettle();
        expect(t.getTopLeft(inner), Offset.zero);
      });
    }
  });

  group('블록 움직임', () {
    test('그림은 누른 순간 절반쯤 움직이고 곧 제자리에 선다', () {
      final e = BlocksEngine(random: Random(1));
      final m = BlocksMotion()..reset(e);
      expect(e.moveRight(), isTrue);
      m.follow(e);
      expect(m.dx, closeTo(-0.55, 0.01));
      for (var i = 0; i < 15; i++) {
        m.advance(1 / 60);
      }
      expect(m.dx, 0);
      expect(m.advance(1 / 60), isFalse);
    });

    test('줄을 지우면 위 줄이 지운 만큼 위에서 내려온다', () {
      // 맨 아래 줄은 한 칸만 비었고, 그 위 줄에는 한 칸만 있다.
      for (var seed = 0; seed < 40; seed++) {
        final e = BlocksEngine(random: Random(seed));
        final m = BlocksMotion()..reset(e);
        final r = Random(seed);
        for (var n = 0; n < 400 && !e.isOver; n++) {
          for (var k = r.nextInt(5); k > 0; k--) {
            r.nextBool() ? e.moveLeft() : e.moveRight();
          }
          if (r.nextBool()) e.rotate();
          m.follow(e);
          e.hardDrop();
          final fell = m.follow(e);
          expect(fell, greaterThanOrEqualTo(0));
          expect(m.rows.length, e.lastCleared);
          for (var y = 0; y < BlocksEngine.rows; y++) {
            expect(m.liftOf(y), inInclusiveRange(0, e.lastCleared));
          }
          if (e.lastCleared > 0) expect(m.liftOf(0), e.lastCleared);
          for (var i = 0; i < 30; i++) {
            m.advance(1 / 60);
          }
          expect(m.rows, isEmpty);
          expect(m.liftOf(0), 0);
          expect(m.streak, 0);
        }
      }
    });
  });
}
