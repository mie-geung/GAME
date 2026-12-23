import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/finale/finale_draw.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/paint_deep.dart';
import 'package:game/src/games/finale/stage_cards.dart';
import 'package:game/src/games/finale/stage_mines.dart';

import 'finale_page_test.dart' as fi;
import 'support/harness.dart';

const _view = ui.Rect.fromLTWH(0, 0, worldW, worldH);

/// 그린 그림에서 ([x], [y]) 자리의 색(0xRRGGBB)을 읽는 함수.
Future<int Function(double x, double y)> _pixels(
  WidgetTester t,
  void Function(FinaleDraw d) paint,
) async {
  late ByteData bytes;
  await t.runAsync(() async {
    final rec = ui.PictureRecorder();
    paint(FinaleDraw(ui.Canvas(rec), _view));
    final image = await rec.endRecording().toImage(393, 852);
    bytes = (await image.toByteData())!;
    image.dispose();
  });
  return (x, y) => bytes.getUint32((y.round() * 393 + x.round()) * 4) >> 8;
}

void main() {
  group('지뢰 찾기: 내 자리', () {
    const night = 0x161616, white = 0xffffff;

    /// 안전한 칸으로 [n]걸음 걷는다.
    void walk(MinesStage s, int n) {
      for (var i = 0; i < n; i++) {
        final l = [
          for (var l = 0; l < MinesStage.lanes; l++)
            if (s.canStep(l) && !s.isMine(s.row + 1, l)) l,
        ].last;
        s.walkTo(l);
        while (s.stepping) {
          s.tick(1 / 60);
        }
      }
    }

    for (final lap in [1, 2, 3]) {
      testWidgets('$lap바퀴: 주인공이 보이고 갈 수 있는 칸만 흰색이다', (t) async {
        for (final steps in [0, 1, 4]) {
          final s = MinesStage(lap: lap, random: Random(7));
          walk(s, steps);
          final at = await _pixels(t, (d) => paintMines(d, s));
          expect(at(worldW / 2, 645), night, reason: '$steps걸음 주인공');
          final z = s.depthOf(s.row + 1.2);
          for (var l = 0; l < MinesStage.lanes; l++) {
            final x = s.screenX(l - 0.3, z);
            if (x < 2 || x > worldW - 2) continue;
            final c = at(x, s.screenY(z));
            if (s.canStep(l)) {
              expect(c, white, reason: '$steps걸음 $l칸');
            } else {
              expect(c, isNot(white), reason: '$steps걸음 $l칸');
            }
          }
        }
      });
    }

    test('탐지기는 손가락을 댄 곳에 그려진다', () {
      final s = MinesStage(lap: 1, random: Random(1));
      for (final x in [120.0, 196.5, 280.0]) {
        s.pointerMove(x, 600, 0, 0);
        expect(
          s.screenX(s.detector, MinesStage.detectorDepth),
          closeTo(x, 0.01),
        );
      }
    });
  });

  group('솔리테어: 카드가 끝까지 떨어진다', () {
    CardsStage late(int lap) {
      final s = CardsStage(lap: lap, random: Random(3));
      while (s.time < graceSeconds + 0.1) {
        if (!s.hopping && s.stood > 0.3) s.hop(s.isRight(0) ? 0 : 1);
        s.tick(1 / 60);
      }
      return s;
    }

    test('떠난 카드는 멈추지 않고 갈수록 빨리 떨어진다', () {
      final s = CardsStage(lap: 1, random: Random(1));
      final side = s.side;
      expect(s.fallenFor(0, side), isNull);
      s.hop(s.isRight(0) ? 0 : 1);
      var last = 0.0, speed = 0.0;
      for (var i = 0; i < 60; i++) {
        s.tick(1 / 60);
        final y = CardsStage.fallOf(s.fallenFor(0, side)!);
        expect(y - last, greaterThan(speed - 0.001));
        speed = y - last;
        last = y;
      }
      expect(last, greaterThan(worldH));
    });

    for (final wrong in [true, false]) {
      test(wrong ? '잘못 밟아 잡혀도 화면 밖까지 간다' : '오래 서 있다 잡혀도 화면 밖까지 간다', () {
        final s = late(1);
        while (s.hopping) {
          s.tick(1 / 60);
        }
        if (wrong) s.hop(s.isRight(0) ? 1 : 0);
        for (var i = 0; i < 300 && s.isPlaying; i++) {
          s.tick(1 / 60);
        }
        expect(s.status, StageStatus.failed);
        expect(s.settling, isTrue);
        while (s.settling) {
          s.after += 1 / 60;
        }
        expect(
          s.focusY + CardsStage.fallOf(s.fallenFor(s.row, s.side)!),
          greaterThan(worldH + 40),
        );
        expect(s.fallenFor(s.row, s.side), closeTo(s.slipping, 1e-6));
      });
    }

    test('연습 시간에 돌아오면 밟던 카드는 다시 붙고 틀린 카드는 없다', () {
      final s = CardsStage(lap: 1, random: Random(5));
      final from = s.side, bad = s.isRight(0) ? 1 : 0;
      s.hop(bad);
      for (var i = 0; i < 60; i++) {
        s.tick(1 / 60);
      }
      expect(s.row, 0);
      expect(s.fallenFor(0, from), isNull);
      expect(s.fallenFor(1, bad), isNotNull);
      expect(s.slipping, 0);
    });

    testWidgets('잡힌 화면에서도 끝까지 움직인 뒤 멈춘다', (t) async {
      await fi.openFinale(
        t,
        values: {'save.finale': fi.saveAt(1, StageId.cards)},
      );
      final s = fi.pageOf(t).stage as CardsStage;
      for (var i = 0; i < 1000 && s.isPlaying; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(s.status, StageStatus.failed);
      // 떨어지는 동안에는 올라오는 어둠이 가리지 않는다.
      expect(find.byKey(const ValueKey('finale-retry')), findsNothing);
      while (s.settling) {
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const ValueKey('finale-retry')), findsOneWidget);
      for (var i = 0; i < 100; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(s.after, greaterThanOrEqualTo(1));
      // 다 떨어진 뒤에는 프레임을 더 쓰지 않는다.
      expect(t.binding.transientCallbackCount, 0);
      await unmount(t);
    });
  });
}
