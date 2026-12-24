import 'dart:math';
import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/finale/finale_run.dart';
import 'package:game/src/games/finale/finale_scene.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/stage_omok.dart';
import 'package:game/src/theme/game_colors.dart';
import 'package:material_ui/material_ui.dart';

import 'finale_engine_test.dart' show run, sane;

/// M6 검정: 스테이지 8 × 바퀴 5 × 씨앗 25 = 1,000 상황을 저마다 여섯 관점으로 본다
/// (6,000 관점). 관점마다 확인이 하나 이상이고, 수는 끝에서 센다.
void main() {
  var views = 0;
  const seeds = 25;

  void eachCase(String name, void Function(StageId id, int lap, int seed) f) {
    for (final id in StageId.values) {
      test('$name: ${id.name} (바퀴 5 × 씨앗 $seeds)', () {
        for (var lap = 1; lap <= finaleLaps; lap++) {
          for (var seed = 0; seed < seeds; seed++) {
            f(id, lap, seed);
            views++;
          }
        }
      });
    }
  }

  eachCase('① 연습 5초 안에는 무엇을 해도 잡히지 않는다', (id, lap, seed) {
    final s = createStage(id, lap, Random(seed));
    final r = Random(seed);
    while (s.isPlaying && s.time < graceSeconds - 0.02) {
      if (r.nextInt(12) == 0) _poke(s, r);
      s.tick(1 / 60);
    }
    expect(s.status, isNot(StageStatus.failed), reason: '$lap $seed');
  });

  eachCase('② 가만히 있으면 언젠가 잡힌다(긴장)', (id, lap, seed) {
    final s = createStage(id, lap, Random(seed + 500));
    run(s, 200);
    // 기운 오목판은 돌이 저절로 떨어져 문이 열릴 수 있다.
    if (s is OmokStage && s.tilting && s.open) return;
    expect(s.status, StageStatus.failed, reason: '$lap $seed');
  });

  eachCase('③ 마구 눌러도 값이 깨지지 않는다(30초)', (id, lap, seed) {
    final s = createStage(id, lap, Random(seed + 900));
    final r = Random(seed * 31 + lap);
    while (s.isPlaying && s.time < 30) {
      if (r.nextInt(5) == 0) _poke(s, r);
      s.tick(r.nextDouble() * 0.05);
      if (r.nextInt(30) == 0) sane(s, '${id.name} $lap $seed ${s.time}');
    }
    sane(s, '${id.name} $lap $seed 끝');
  });

  eachCase('④ 화면 밖·이상한 좌표를 눌러도 멀쩡하다', (id, lap, seed) {
    final s = createStage(id, lap, Random(seed));
    final r = Random(seed);
    for (var i = 0; i < 60 && s.isPlaying; i++) {
      double far() => (r.nextDouble() - 0.5) * 1e5;
      s
        ..pointerDown(far(), far())
        ..pointerMove(far(), far(), far(), far())
        ..tap(far(), far());
      if (r.nextBool()) {
        s.pointerUp(far(), far());
      } else {
        s.pointerCancel();
      }
      s.tick(1 / 30);
    }
    sane(s, '${id.name} $lap $seed');
  });

  eachCase('⑤ 같은 씨앗·같은 입력이면 늘 같은 결과', (id, lap, seed) {
    String play() {
      final s = createStage(id, lap, Random(seed));
      final r = Random(seed + 7);
      for (var i = 0; i < 600 && s.isPlaying; i++) {
        if (i % 9 == 0) _poke(s, r);
        s.tick(1 / 60);
      }
      return '${s.status} ${s.time} ${s.progress} ${s.focusY} ${s.heroAt}';
    }

    expect(play(), play());
  });

  // ⑥ 그림: 아무 때나 멈춰도 그릴 수 있고, 어떤 화면 비율에서도 빈 곳이 없다.
  const sizes = [
    Size(393, 852),
    Size(320, 568),
    Size(430, 932),
    Size(360, 800),
    Size(800, 600),
  ];
  for (final id in StageId.values) {
    testWidgets('⑥ 그림: ${id.name} (바퀴 5 × 씨앗 $seeds, 화면 5가지)', (t) async {
      await t.runAsync(() async {
        for (var lap = 1; lap <= finaleLaps; lap++) {
          for (var seed = 0; seed < seeds; seed++) {
            final s = createStage(id, lap, Random(seed));
            final r = Random(seed);
            final until = r.nextDouble() * 14;
            while (s.isPlaying && s.time < until) {
              if (r.nextInt(8) == 0) _poke(s, r);
              s.tick(1 / 30);
            }
            final scene = FinaleScene()
              ..stage = s
              ..from = s
              ..still = seed.isEven
              ..t = r.nextDouble()
              ..phase = [
                FinalePhase.play,
                FinalePhase.play,
                FinalePhase.door,
                FinalePhase.failed,
                FinalePhase.lapDone,
              ][seed % 5];
            final size = sizes[(seed ~/ 5) % 5];
            final fit = WorldFit.of(size, 120);
            // 노는 곳(세계 132~852)이 위 막대 아래에 다 보인다.
            expect(fit.view.left, lessThanOrEqualTo(0.01));
            expect(fit.view.right, greaterThanOrEqualTo(worldW - 0.01));
            expect(fit.view.bottom, closeTo(worldH, 0.01));
            expect(fit.toWorld(const Offset(0, 120)).dy, lessThan(132.01));
            final rec = PictureRecorder();
            FinalePainter(scene, fit).paint(Canvas(rec), size);
            final pic = rec.endRecording();
            if (seed % 5 == 0) {
              // 네 모서리가 투명하게 비지 않는다.
              final w = size.width.round(), h = size.height.round();
              final image = await pic.toImage(w, h);
              final data = (await image.toByteData())!;
              for (final (x, y) in [
                (1, 1),
                (w - 2, 1),
                (1, h - 2),
                (w - 2, h - 2),
              ]) {
                expect(
                  data.getUint8((y * w + x) * 4 + 3),
                  255,
                  reason: '${id.name} $lap $seed $x,$y',
                );
              }
              image.dispose();
            }
            pic.dispose();
            scene.dispose();
            views++;
          }
        }
      });
    });
  }

  test('본 관점은 3,000가지가 넘는다', () {
    expect(views, greaterThanOrEqualTo(3000));
    // 어두운 화면의 보조 글자 대비 4.5:1 이상.
    double lum(Color c) => c.computeLuminance();
    final ratio =
        (lum(GameColors.nightSub) + 0.05) / (lum(GameColors.night) + 0.05);
    expect(ratio, greaterThan(4.5));
  });
}

/// 아무 입력이나 하나.
void _poke(FinaleStage s, Random r) {
  final x = r.nextDouble() * worldW, y = 140 + r.nextDouble() * 700;
  switch (r.nextInt(8)) {
    case 0:
      s.pointerDown(x, y);
    case 1:
      s.pointerMove(x, y, r.nextDouble() * 80 - 40, r.nextDouble() * 80 - 40);
    case 2:
      s.pointerUp(x, y);
    case 3:
      s.tap(x, y);
    case 4:
      s.swipe(Dir.values[r.nextInt(4)]);
    case 5:
      s.keyDown(StageKey.values[r.nextInt(5)]);
    case 6:
      s.keyUp(StageKey.values[r.nextInt(5)]);
    default:
      s.pointerCancel();
  }
}
