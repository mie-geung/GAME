import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/finale/finale_draw.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/paint_flat.dart';
import 'package:game/src/games/finale/stage_omok.dart';

import 'finale_page_test.dart' as fi;

/// 눈으로 볼 그림을 남기는 곳. 폴더가 없으면 남기지 않는다.
final _shots = Directory('/tmp/m10-shots');

/// 돌을 [stones]만 놓고 연습 시간이 끝난 판.
OmokStage board(
  List<(double, double)> stones, {
  int lap = 1,
  double x = 196,
  double y = 480,
}) => OmokStage(lap: lap, random: Random(3))
  ..time = graceSeconds + 0.1
  ..stones.clear()
  ..stones.addAll([for (final (a, b) in stones) SlideStone(a, b)..age = 1])
  ..x = x
  ..y = y;

/// [ok]가 될 때까지 흘린다. [seconds] 안에 안 되면 false.
bool until(OmokStage s, bool Function() ok, [double seconds = 6]) {
  final end = s.time + seconds;
  while (s.isPlaying && s.time < end) {
    if (ok()) return true;
    s.tick(1 / 120);
  }
  return ok();
}

void main() {
  group('떨어지면 끝', () {
    test('너무 세게 날아가면 네 쪽 어디로든 떨어진다', () {
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final s = board(const [], y: 485);
        s.launch((-dx * 120.0, -dy * 120.0));
        until(s, () => !s.isPlaying);
        expect(s.status, StageStatus.failed, reason: '$dx,$dy');
        expect(s.fell, isTrue);
        expect(s.settling, isTrue);
        s.after = OmokStage.fallSeconds;
        expect(s.settling, isFalse);
      }
    });

    test('연습 시간에는 떨어지지 않고 튕긴다', () {
      final s = board(const [])..time = 0;
      s.launch((120, 0));
      until(s, () => s.vx > 0, 2);
      expect(s.isPlaying, isTrue);
      expect(s.fell, isFalse);
      expect(s.x, inInclusiveRange(OmokStage.left, OmokStage.right));
    });

    test('보여 준 자리에 멈춘다', () {
      for (final p in const [(30.0, 0.0), (0.0, 60.0), (-40.0, 20.0)]) {
        final s = board(const []);
        final (x, y) = s.landing(p);
        s.launch(p);
        until(s, () => s.vx == 0 && s.vy == 0);
        expect((s.x - x).abs() + (s.y - y).abs(), lessThan(6), reason: '$p');
      }
    });

    test('문이 열리면 문으로 나가는 것은 떨어지는 것이 아니다', () {
      final s = board(const [], y: 300)..knocked = 8;
      s.launch((0, 120));
      until(s, () => !s.isPlaying);
      expect(s.status, StageStatus.cleared);
      expect(s.fell, isFalse);
    });
  });

  group('나를 노리는 돌', () {
    test('보여 준 뒤 달려들고, 가만히 있으면 보여 준 만큼 밀린다', () {
      for (var lap = 1; lap <= 2; lap++) {
        final s = board(const [(196, 300)], lap: lap);
        expect(until(s, () => s.threat != null), isTrue);
        expect(s.threat!.left, OmokStage.aimTime);
        final (x, y) = s.pushedTo!;
        final from = s.y;
        expect(until(s, () => s.stones.any((t) => t.charging), 2), isTrue);
        expect(until(s, () => !s.ready, 2), isTrue);
        until(s, () => s.vx == 0 && s.vy == 0, 3);
        expect(s.y, greaterThan(from + 80));
        expect((s.x - x).abs() + (s.y - y).abs(), lessThan(14));
      }
    });

    test('가장자리에 가만히 있으면 밀려나 떨어진다', () {
      final s = board(const [(196, 480)], x: 60);
      until(s, () => s.threat != null);
      expect(s.danger, isNotNull);
      until(s, () => !s.isPlaying, 4);
      expect(s.fell, isTrue);
      expect(s.x, lessThan(OmokStage.left));
    });

    test('방향이 굳은 뒤 옆으로 비키면 피한다', () {
      final s = board(const [(196, 480)], x: 60);
      until(s, () => s.threat != null);
      until(s, () => (s.threat?.left ?? 0) <= OmokStage.lockTime);
      expect(s.threat, isNotNull);
      s.launch((0, 60));
      until(s, () => s.threat == null);
      until(s, () => s.stones.every((t) => !t.charging));
      expect(s.isPlaying, isTrue);
      // 빗나간 돌은 스스로 떨어지고, 떨어진 돌로 센다.
      expect(s.knocked, 1);
    });

    test('먼저 쳐서 밀면 노리던 것을 멈춘다', () {
      final s = board(const [(196, 300)]);
      until(s, () => s.threat != null);
      s.launch((0, 80));
      until(s, () => s.threat == null, 1);
      expect(s.stones.any((t) => t.charging), isFalse);
      expect(s.isPlaying, isTrue);
    });

    test('달려드는 돌을 마주 받아치면 돌이 튕겨 나간다', () {
      final s = board(const [(196, 230)]);
      until(s, () => s.threat != null);
      until(s, () => s.stones.any((t) => t.charging));
      s.launch((0, 120));
      until(s, () => s.knocked > 0, 3);
      expect(s.knocked, 1);
      expect(s.isPlaying, isTrue);
    });

    test('다른 돌이 사이를 막으면 노리지 않는다', () {
      final s = board(const [(196, 250), (196, 370)], y: 480);
      expect(until(s, () => s.threat != null), isTrue);
      expect(s.threat!.stone.y, 370);
    });
  });

  test('가만히 있으면 60초 안에 꼭 끝난다', () {
    for (var lap = 1; lap <= 3; lap++) {
      for (var seed = 0; seed < 60; seed++) {
        final s = OmokStage(lap: lap, random: Random(seed));
        until(s, () => false, 60);
        expect(s.status, StageStatus.failed, reason: '$lap $seed');
        expect(s.time, greaterThanOrEqualTo(graceSeconds));
      }
    }
  });

  test('노릴 때와 떨어질 때 빨강이 보인다', () async {
    Future<int> red(OmokStage s, String name) async {
      final rec = ui.PictureRecorder();
      paintOmok(
        FinaleDraw(ui.Canvas(rec), const ui.Rect.fromLTWH(0, 0, 393, 852)),
        s,
      );
      final image = await rec.endRecording().toImage(393, 852);
      if (_shots.existsSync()) {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${_shots.path}/$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      }
      final b = (await image.toByteData())!;
      var n = 0;
      for (var i = 0; i < b.lengthInBytes; i += 4) {
        if (b.getUint8(i) > 220 && b.getUint8(i + 1) < 90) n++;
      }
      return n;
    }

    expect(await red(OmokStage(lap: 1, random: Random(4)), '1_start'), 0);
    final s = board(const [(280, 440), (320, 415)], x: 90, y: 540);
    // 새 돌이 사이를 막지 않게 놓일 자리를 지우며 흘린다.
    bool alone(bool ok) {
      s.targets.clear();
      return ok;
    }

    until(s, () => alone((s.threat?.left ?? 9) < 0.6));
    expect(s.threat, isNotNull);
    s.pull = (-20, 60);
    expect(await red(s, '2_aim'), greaterThan(200));
    s.pull = (-110, 20);
    expect(await red(s, '3_far'), greaterThan(200));
    s.pull = null;
    until(s, () => alone(s.stones.any((t) => t.charging)));
    until(s, () => alone(false), 0.12);
    expect(await red(s, '4_charge'), greaterThan(50));
    until(s, () => !s.isPlaying);
    for (final (i, t) in const [0.0, 0.25, 0.5].indexed) {
      s.after = t;
      expect(await red(s, '5_fall_$i'), greaterThan(200));
    }
  });

  testWidgets('떨어지는 동안은 보여 주고, 그 뒤에 다시 하기가 나온다', (t) async {
    await fi.openFinale(t, values: {'save.finale': fi.saveAt(1, StageId.omok)});
    final p = fi.pageOf(t);
    final s = p.stage as OmokStage;
    while (s.isPlaying && !(s.time > 5.2 && s.ready)) {
      await t.pump(const Duration(milliseconds: 16));
    }
    s
      ..stones.clear()
      ..launch((120, 0));
    while (s.isPlaying) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(s.fell, isTrue);
    final retry = find.byKey(const ValueKey('finale-retry'));
    await t.pump(const Duration(milliseconds: 300));
    expect(retry, findsNothing);
    for (var i = 0; i < 80; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(t.binding.transientCallbackCount, 0);
    await t.tap(retry);
    await t.pump(const Duration(milliseconds: 16));
    expect(p.stage, isNot(same(s)));
    expect((p.stage as OmokStage).fell, isFalse);
    await t.pumpWidget(const SizedBox());
  });
}
