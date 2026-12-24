import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/finale/finale_run.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/stage_blocks.dart';
import 'package:game/src/games/finale/stage_cards.dart';
import 'package:game/src/games/finale/stage_last.dart';
import 'package:game/src/games/finale/stage_merge.dart';
import 'package:game/src/games/finale/stage_mines.dart';
import 'package:game/src/games/finale/stage_omok.dart';
import 'package:game/src/games/finale/stage_plane.dart';
import 'package:game/src/games/finale/stage_sudoku.dart';

import 'support/finale_bots.dart';

/// [s]를 [seconds]까지 흘린다.
void run(FinaleStage s, double seconds) {
  final end = s.time + seconds;
  while (s.isPlaying && s.time < end - 1e-6) {
    s.tick(1 / 60);
  }
}

/// 상태가 멀쩡한지: 숫자가 유한하고 세계 안에 있고, 있을 수 없는 상태가 없다.
void sane(FinaleStage s, String why) {
  void inside(double v, double lo, double hi, String what) {
    expect(v.isFinite && v >= lo && v <= hi, isTrue, reason: '$why $what=$v');
  }

  inside(s.progress, 0, 1, '진행');
  inside(s.focusY, -200, 1100, '높이');
  expect(s.ghosts.length, lessThanOrEqualTo(4), reason: why);
  switch (s) {
    case BlocksStage():
      inside(s.heroX, 0, s.cols + 0.0, 'x');
      inside(s.heroY, -1, s.ledgeTop + 1, 'y');
      for (var x = 0; x < s.cols; x++) {
        inside(s.heights[x].toDouble(), 0, s.ledgeTop + 0.0, '칸 높이');
        // 밟는 높이와 보이는 모양이 같다.
        for (var y = 0; y < s.heights[x]; y++) {
          expect(s.settled.contains((x, y)), isTrue, reason: '$why 빈틈');
        }
      }
      for (var x = 0; x + 1 < s.dropCols; x++) {
        expect(
          (s.heights[x] - s.heights[x + 1]).abs(),
          lessThanOrEqualTo(BlocksStage.maxClimb),
          reason: '$why 못 오르는 벽',
        );
      }
    case SudokuStage():
      expect(s.isWall(s.at), isFalse, reason: '$why 벽 속');
      inside(s.between, 0, 1.2, '사이');
    case MinesStage():
      inside(s.lane.toDouble(), 0, s.lanes - 1, '칸');
      inside(s.detector, 0, s.lanes - 1, '탐지기');
      inside(s.row.toDouble(), -1, s.rows.toDouble(), '줄');
    case MergeStage():
      inside(s.x, 0, worldW, 'x');
      inside(s.y, MergeStage.top, MergeStage.bottom, 'y');
      expect(s.value & (s.value - 1), 0, reason: '$why 2의 거듭제곱');
      expect(s.tiles.length, lessThan(12), reason: why);
      for (final t in s.tiles) {
        expect(t.x.isFinite && t.y.isFinite, isTrue, reason: why);
      }
    case CardsStage():
      inside(s.row.toDouble(), 0, s.rows.toDouble(), '줄');
      expect(s.side == 0 || s.side == 1, isTrue);
    case OmokStage():
      // 떨어지는 순간에는 한 걸음만큼 판을 벗어나 있다.
      final out = s.fell ? 12.0 : 0.0;
      inside(s.x, OmokStage.left - out, OmokStage.right + out, 'x');
      inside(s.y, OmokStage.top - out, OmokStage.bottom + out, 'y');
      expect(s.stones.length, lessThan(26), reason: why);
      for (final t in s.stones) {
        expect(t.x.isFinite && t.y.isFinite, isTrue, reason: why);
      }
    case PlaneStage():
      inside(s.x, -1, 1, 'x');
      inside(s.y, -1, 1, 'y');
      inside(s.shield.toDouble(), 0, 3, '방어막');
      expect(s.bullets.length, lessThan(40), reason: why);
    case LastStage():
      inside(s.x, 0, 5, 'x');
      inside(s.z, 0, 4, 'z');
      inside(s.height, 0, 1, '높이');
  }
}

void main() {
  group('공통', () {
    test('같은 씨앗과 입력이면 화면 프레임 수가 달라도 결과가 같다', () {
      for (final id in StageId.values) {
        for (var lap = 1; lap <= finaleLaps; lap++) {
          final a = createStage(id, lap, Random(5));
          final b = createStage(id, lap, Random(5));
          for (var i = 0; i < 1200; i++) {
            a.tick(1 / 60);
          }
          for (var i = 0; i < 2400; i++) {
            b.tick(1 / 120);
          }
          expect(a.status, b.status, reason: '$id $lap');
          expect(a.time, closeTo(b.time, 0.02), reason: '$id $lap');
          expect(a.progress, closeTo(b.progress, 0.02), reason: '$id $lap');
        }
      }
    });

    test('오래 멈췄다 와도 한 번에 0.1초까지만 흐른다', () {
      for (final id in StageId.values) {
        final s = createStage(id, 1, Random(1))..tick(30);
        expect(s.time, lessThanOrEqualTo(0.101), reason: '$id');
        final t = s.time;
        s
          ..tick(-1)
          ..tick(0)
          ..tick(double.nan)
          ..tick(double.infinity);
        expect(s.time, t);
      }
    });

    test('끝난 스테이지는 더 움직이지 않는다', () {
      for (final id in StageId.values) {
        final s = createStage(id, 1, Random(1))..clear();
        final t = s.time;
        s
          ..tick(0.1)
          ..clear();
        expect(s.time, t);
        expect(s.fail(), isFalse);
        expect(s.status, StageStatus.cleared);
        expect(s.takeCues(), [StageCue.success]);
        expect(s.takeCues(), isEmpty);
      }
    });

    test('느린 흐름은 같은 시간에 덜 나아간다', () {
      final a = createStage(StageId.plane, 1, Random(1));
      final b = createStage(StageId.plane, 1, Random(1))..pace = 0.8;
      for (var i = 0; i < 100; i++) {
        a.tick(1 / 60);
        b.tick(1 / 60);
      }
      expect(b.time / a.time, closeTo(0.8, 0.02));
    });
  });

  group('깰 수 있다', () {
    for (final id in StageId.values) {
      for (var lap = 1; lap <= finaleLaps; lap++) {
        test('${id.name} $lap바퀴: 봇 40판', () {
          var wins = 0;
          final times = <double>[];
          for (var seed = 100; seed < 140; seed++) {
            final s = createStage(id, lap, Random(seed));
            final t = FinaleBot(s, seed).play();
            expect(s.status, isNot(StageStatus.playing), reason: '끝없음 $seed');
            if (s.status == StageStatus.cleared) {
              wins++;
              times.add(t);
            }
          }
          // 블록은 단순한 봇이 자주 깔린다. 그래도 절반은 넘어야 한다. 오목은
          // 바퀴가 오를수록 떨어지기 쉽게 만들었다.
          final least = switch (id) {
            // 4·5바퀴는 판이 커서 오래 걸리고 더 자주 깔린다.
            StageId.blocks => const [20, 20, 20, 12, 7][lap - 1],
            StageId.omok => const [36, 26, 22, 14, 10][lap - 1],
            _ => 36,
          };
          expect(wins, greaterThanOrEqualTo(least));
          times.sort();
          expect(times[times.length ~/ 2], inInclusiveRange(8, 80));
        });
      }
    }
  });

  group('1. 블록', () {
    test('못 오르는 높이는 막히고, 두 칸까지는 오른다', () {
      final s = BlocksStage(lap: 1, random: Random(1));
      s.heights
        ..[2] = 1
        ..[3] = 3
        ..[4] = 6;
      expect(s.floorFor(3, 1), 3);
      expect(s.floorFor(4, 3), isNull);
      expect(s.floorFor(4, 4), 6);
      expect(s.floorFor(0, 9), 2);
    });

    test('왼쪽·오른쪽을 누르고 있는 동안만 움직인다', () {
      final s = BlocksStage(lap: 1, random: Random(1));
      final x = s.heroX;
      s.pointerDown(350, 500);
      run(s, 0.2);
      expect(s.heroX, greaterThan(x + 0.5));
      s.pointerUp(350, 500);
      final stop = s.heroX;
      run(s, 0.2);
      expect(s.heroX, stop);
      s.keyDown(StageKey.left);
      run(s, 0.1);
      expect(s.heroX, lessThan(stop));
      s.keyUp(StageKey.left);
    });

    test('3바퀴는 왼쪽 끝을 지나면 오른쪽 끝(높이가 맞을 때)', () {
      final s = BlocksStage(lap: 3, random: Random(1))
        ..heroX = 0.4
        ..heroY = 10;
      s.heights[0] = 10;
      s.pointerDown(10, 500);
      run(s, 0.25);
      expect(s.heroX, greaterThan(8.5));
      final low = BlocksStage(lap: 3, random: Random(1))..heroX = 0.4;
      low.pointerDown(10, 500);
      run(low, 0.4);
      expect(low.heroX, lessThan(1));
    });
  });

  group('검정에서 나온 버그', () {
    test('2바퀴: 옆 블록은 양쪽에서 모두 판 안까지 온다', () {
      final reached = {1: 0, -1: 0};
      for (var seed = 0; seed < 40; seed++) {
        final s = BlocksStage(lap: 2, random: Random(seed));
        final bot = FinaleBot(s, seed);
        while (s.isPlaying && s.time < 40) {
          bot.act();
          s.tick(1 / 60);
          final b = s.side;
          if (b != null && b.warn <= 0 && b.x > 2 && b.x < 7) {
            reached[b.dir] = reached[b.dir]! + 1;
          }
        }
      }
      expect(reached[1], greaterThan(0));
      expect(reached[-1], greaterThan(0));
    });

    test('블록: 누르고 있던 키로 돌아간다', () {
      final s = BlocksStage(lap: 1, random: Random(1));
      s
        ..keyDown(StageKey.right)
        ..keyDown(StageKey.left)
        ..keyUp(StageKey.left);
      final x = s.heroX;
      run(s, 0.1);
      expect(s.heroX, greaterThan(x));
      s.keyUp(StageKey.right);
      run(s, 0.05);
      expect(s.moving, isFalse);
    });

    test('지뢰: 걷는 동안에는 그 줄을 밟아도 터지지 않는다', () {
      var tried = 0;
      for (var seed = 0; seed < 300; seed++) {
        final s = MinesStage(lap: 3, random: Random(seed));
        s.walkTo([1, 2, 3].firstWhere((l) => !s.isMine(0, l)));
        // 지뢰가 바로 앞 줄에서 걸을 때까지 연습 시간에 머문다.
        for (var i = 0; i < 1200 && s.walking?.row != s.row + 1; i++) {
          s
            ..time = 1
            ..tick(1 / 60);
        }
        s.time = 6;
        final w = s.walking;
        if (w == null || w.row != s.row + 1 || !s.canStep(w.to)) continue;
        tried++;
        expect(s.isMine(w.row, w.to), isTrue);
        s.walkTo(w.to);
        expect(s.isPlaying, isTrue);
      }
      expect(tried, greaterThan(5));
    });

    test('지뢰: 그려진 칸을 누르면 그 칸을 밟는다', () {
      for (var lane = 1; lane <= 3; lane++) {
        for (final z in [2.95, 3.4, 3.85]) {
          for (final at in [lane - 0.45, lane + 0.45]) {
            final s = MinesStage(lap: 1, random: Random(1));
            for (final row in s.mines) {
              row.fillRange(0, 5, false);
            }
            s.tap(s.screenX(at, z), s.screenY(z));
            expect((s.row, s.lane), (0, lane), reason: '$at $z');
          }
        }
      }
    });

    test('솔리테어: 연습 시간에 디딘 틀린 걸음은 5초가 지나도 돌아온다', () {
      final s = CardsStage(lap: 1, random: Random(3))..time = 4.8;
      s.hop(s.isRight(0) ? 1 : 0);
      run(s, 0.6);
      expect(s.isPlaying, isTrue);
      expect(s.row, 0);
    });

    test('합치기: 반으로 줄어든 바로 뒤에는 잡히지 않는다', () {
      final s = MergeStage(lap: 3, random: Random(1))..tiles.clear();
      s
        ..time = 6
        ..value = 16
        ..x = s.halvers.first.$1
        ..y = s.halvers.first.$2
        ..tiles.add(NumberTile(16 * 2, s.x + 82, s.y));
      run(s, 0.1);
      expect(s.value, 8);
      expect(s.isPlaying, isTrue);
    });
  });

  group('2. 스도쿠', () {
    test('300판: 문까지 길이 있고, 시작과 문은 길이다', () {
      for (var i = 0; i < 300; i++) {
        final s = SudokuStage(lap: 1 + i % finaleLaps, random: Random(i));
        expect(s.hintFrom(s.start), isNotNull, reason: '$i');
        expect(s.isWall(s.door), isFalse);
        for (var x = 0; x < s.cols; x++) {
          expect(s.isWall((x, 0)) && s.isWall((x, s.rows - 1)), isTrue);
        }
        for (var y = 0; y < s.rows; y++) {
          expect(s.isWall((0, y)) && s.isWall((s.cols - 1, y)), isTrue);
          expect(s.digitAt((3, y)), inInclusiveRange(1, 9));
        }
      }
    });

    test('밀면 갈림길까지 달리고, 벽 쪽으로 밀면 그대로', () {
      final s = SudokuStage(lap: 1, random: Random(2));
      final blocked = Dir.values.firstWhere((d) => !s.exits(s.at).contains(d));
      s.swipe(blocked);
      run(s, 0.3);
      expect(s.at, s.start);
      s.swipe(s.exits(s.at).first);
      run(s, 3);
      expect(s.at, isNot(s.start));
      expect(s.heading, isNull);
      expect(s.exits(s.at).length, isNot(2));
    });

    test('2바퀴: 벽이 바뀌어도 문까지 길이 남는다', () {
      for (var seed = 0; seed < 20; seed++) {
        final s = SudokuStage(lap: 2, random: Random(seed));
        s.swipe(s.exits(s.at).first);
        var seen = 0;
        while (s.isPlaying && s.time < 30) {
          s.tick(1 / 60);
          if (s.wallRevision > seen) {
            seen = s.wallRevision;
            if (!s.dark.contains(s.at)) {
              expect(
                s.hintFrom(s.at) != null || s.dark.isNotEmpty,
                isTrue,
                reason: '$seed',
              );
            }
          }
        }
      }
    });
  });

  group('3. 지뢰 찾기', () {
    test('300판: 어느 안전한 칸에서도 다음 안전한 칸이 있다', () {
      for (var i = 0; i < 300; i++) {
        final s = MinesStage(lap: 1 + i % finaleLaps, random: Random(i));
        expect(s.rows, [12, 18, 24, 28, 32][i % finaleLaps]);
        for (var r = -1; r < s.rows - 1; r++) {
          for (var l = 0; l < s.lanes; l++) {
            if (r < 0 ? l != s.middle : s.isMine(r, l)) continue;
            final ok = [
              l - 1,
              l,
              l + 1,
            ].any((n) => n >= 0 && n < s.lanes && !s.isMine(r + 1, n));
            expect(ok, isTrue, reason: '판 $i 줄 $r 칸 $l');
          }
        }
      }
    });

    test('3바퀴: 지뢰가 걸어 다녀도 막히지 않는다', () {
      var walked = 0;
      for (var seed = 0; seed < 40; seed++) {
        final s = MinesStage(lap: 3, random: Random(seed));
        while (s.isPlaying && s.time < 16) {
          s.tick(1 / 60);
          if (s.walking != null) walked++;
          expect(
            [
              for (var l = 0; l < 5; l++)
                if (s.canStep(l)) l,
            ].any((l) => !s.isMine(s.row + 1, l)),
            isTrue,
          );
        }
      }
      expect(walked, greaterThan(100));
    });

    test('연습 시간에 밟으면 제자리, 그 뒤에 밟으면 잡힌다', () {
      MinesStage make() {
        for (var seed = 0; ; seed++) {
          final s = MinesStage(lap: 1, random: Random(seed));
          if (s.isMine(0, 2)) return s;
        }
      }

      final a = make();
      a.walkTo(2);
      expect(a.isPlaying, isTrue);
      expect(a.row, -1);
      expect(a.scanned, contains((0, 2)));
      final b = make()..time = 6;
      b.walkTo(2);
      expect(b.status, StageStatus.failed);
    });

    test('신호는 지뢰 위에서 5, 두 칸 옆은 건너갈 수 없다', () {
      final s = MinesStage(lap: 1, random: Random(4));
      for (var l = 0; l < 5; l++) {
        s.detector = l.toDouble();
        expect(s.signal == 5, s.isMine(0, l), reason: '$l');
      }
      s.walkTo(0);
      expect(s.row, -1);
    });
  });

  group('4. 숫자 합치기', () {
    test('같은 숫자는 두 배, 큰 숫자에 닿으면 잡힌다', () {
      final s = MergeStage(lap: 1, random: Random(1))..tiles.clear();
      s.tiles.add(NumberTile(2, s.x, s.y));
      s.tick(1 / 60);
      expect(s.value, 4);
      s
        ..time = 6
        ..tiles.clear()
        ..tiles.add(NumberTile(16, s.x + 10, s.y));
      s.tick(1 / 60);
      expect(s.status, StageStatus.failed);
    });

    test('문이 열린 뒤에는 숫자가 더 커지지 않고, 큰 숫자는 계속 쫓아온다', () {
      final s = MergeStage(lap: 1, random: Random(511));
      run(s, 200);
      expect(s.value, lessThanOrEqualTo(s.goal));
      expect(s.status, StageStatus.failed);
    });

    test('3바퀴: 반 칸은 나도 큰 숫자도 반으로 줄인다', () {
      final s = MergeStage(lap: 3, random: Random(1))..tiles.clear();
      s
        ..value = 16
        ..x = s.halvers.first.$1
        ..y = s.halvers.first.$2;
      s.tick(1 / 60);
      expect(s.value, 8);
      s.tick(1 / 60);
      expect(s.value, 8, reason: '바로 또 줄지 않는다');
      expect(s.goal, 256);
    });
  });

  group('5. 솔리테어', () {
    test('줄마다 맞는 카드가 정확히 하나', () {
      for (var i = 0; i < 150; i++) {
        final s = CardsStage(lap: 1 + i % finaleLaps, random: Random(i))
          ..time = 0;
        while (s.isPlaying && s.row < s.rows) {
          expect(s.isRight(0), isNot(s.isRight(1)), reason: '$i 줄 ${s.row}');
          final from = s.track[s.row][s.side];
          final right = s.isRight(0) ? 0 : 1;
          final to = s.track[s.row + 1][right];
          expect(to.red, isNot(from.red));
          if (s.lap > 1) {
            // 화살표 방향은 '4·5바퀴' 묶음에서 따로 본다.
            expect(to.rank, (from.rank + (s.rising ? 0 : 11)) % 13 + 1);
          }
          s.hop(right);
          while (s.hopping && s.isPlaying) {
            s.tick(1 / 60);
          }
        }
        expect(s.row, s.rows);
      }
    });

    test('틀린 카드는 떨어진다(연습 시간엔 돌아온다)', () {
      final s = CardsStage(lap: 1, random: Random(3));
      s.hop(s.isRight(0) ? 1 : 0);
      run(s, 1);
      expect(s.isPlaying, isTrue);
      expect(s.row, 0);
      s.time = 6;
      s.hop(s.isRight(0) ? 1 : 0);
      run(s, 1);
      expect(s.status, StageStatus.failed);
    });
  });

  group('6. 오목', () {
    test('다섯 개가 이어지면 끝, 네 개는 괜찮다', () {
      for (final (dx, dy) in const [(1, 0), (0, 1), (1, 1), (1, -1)]) {
        for (final n in [4, 5]) {
          final s = OmokStage(lap: 1, random: Random(1))
            ..time = 6
            ..stones.clear()
            ..y = 790
            ..x = 40;
          for (var k = 0; k < n; k++) {
            s.stones.add(
              SlideStone(OmokStage.px(2 + dx * k), OmokStage.py(7 + dy * k)),
            );
          }
          s.tick(1 / 60);
          expect(s.isPlaying, n == 4, reason: '$dx,$dy $n');
          if (n == 5) expect(s.line, hasLength(5));
        }
      }
    });

    test('당긴 반대쪽으로 날아가고, 살짝 당기면 그대로', () {
      final s = OmokStage(lap: 1, random: Random(1));
      s
        ..pointerDown(200, 600)
        ..pointerMove(200, 605, 0, 5)
        ..pointerUp(200, 605);
      expect(s.ready, isTrue);
      s
        ..pointerDown(200, 600)
        ..pointerMove(200, 700, 0, 100)
        ..pointerUp(200, 700);
      expect(s.vy, lessThan(-500));
      expect(s.vx, closeTo(0, 1e-9));
    });
  });

  group('7. 비행기', () {
    test('세 번 맞으면 끝, 맞은 직후엔 잠깐 안전', () {
      final s = PlaneStage(lap: 1, random: Random(1))..time = 6;
      void hit() => s.bullets.add(Bullet(0, 0, s.x, s.y, 1)..left = 0.001);
      hit();
      s.tick(1 / 60);
      expect(s.shield, 2);
      hit();
      s.tick(1 / 60);
      expect(s.shield, 2);
      for (var i = 0; i < 2; i++) {
        s.safe = 0;
        hit();
        s.tick(1 / 60);
      }
      expect(s.status, StageStatus.failed);
    });

    test('길이는 30·45·60·65·75초', () {
      expect(
        [
          for (var lap = 1; lap <= finaleLaps; lap++)
            PlaneStage(lap: lap, random: Random(1)).length,
        ],
        [30, 45, 60, 65, 75],
      );
    });
  });

  group('8. 마지막 판', () {
    test('빈칸까지 늘 시간 안에 걸어갈 수 있다', () {
      for (var i = 0; i < 150; i++) {
        final s = LastStage(lap: 1 + i % finaleLaps, random: Random(i));
        while (s.isPlaying) {
          final (c, r) = s.hole;
          s.walkTo(c + 0.5, r + 0.5);
          s.tick(1 / 60);
        }
        expect(s.status, StageStatus.cleared, reason: '$i');
      }
    });

    test('누른 바닥 자리와 걷는 자리가 같다', () {
      for (var c = 0; c < 5; c++) {
        for (var r = 0; r < 4; r++) {
          final s = LastStage(lap: 1, random: Random(1));
          s.goTo(
            LastStage.screenX(c + 0.5, r + 0.5),
            LastStage.floorY(r + 0.5),
          );
          run(s, 2.5);
          expect(s.x, closeTo(c + 0.5, 0.05));
          expect(s.z, closeTo(r + 0.5, 0.05));
        }
      }
    });
  });

  group('4·5바퀴', () {
    test('블록: 판이 커지고 문은 더 멀리, 더 높이 있다', () {
      final size = [
        for (var lap = 1; lap <= finaleLaps; lap++)
          () {
            final s = BlocksStage(lap: lap, random: Random(1));
            return (s.cols, s.ledgeTop);
          }(),
      ];
      expect(size, [(10, 12), (10, 12), (10, 12), (16, 18), (22, 24)]);
    });

    test('블록: 다 쌓이면 어느 칸에서도 문까지 걸어 올라갈 수 있다', () {
      for (var i = 0; i < 40; i++) {
        final s = BlocksStage(lap: 4 + i % 2, random: Random(i));
        // 주인공은 두고 쌓기만 본다(연습 시간이라 잡히지 않게).
        while (!s.piled) {
          s
            ..time = 0
            ..tick(1 / 60);
        }
        for (var x = 0; x + 1 < s.cols; x++) {
          expect(
            s.heights[x + 1] - s.heights[x],
            lessThanOrEqualTo(BlocksStage.maxClimb),
            reason: '$i $x ${s.heights}',
          );
        }
      }
    });

    test('큰 판: 화면이 주인공을 따라가고 판 밖은 보여 주지 않는다', () {
      for (var i = 0; i < 20; i++) {
        for (final id in const [StageId.blocks, StageId.sudoku]) {
          final s = createStage(id, 4 + i % 2, Random(i));
          final bot = FinaleBot(s, i);
          final (w, h) = switch (s) {
            BlocksStage() => (
              s.cols * BlocksStage.cell,
              s.ledgeTop * BlocksStage.cell,
            ),
            SudokuStage() => (
              s.cols * SudokuStage.cell + 2 * SudokuStage.left,
              s.rows * SudokuStage.cell,
            ),
            _ => (0.0, 0.0),
          };
          var wait = 0.0;
          while (s.isPlaying && s.time < 120) {
            wait -= 1 / 60;
            if (wait <= 0) wait = bot.act();
            s.tick(1 / 60);
            expect(s.camX, inInclusiveRange(-0.01, w - worldW + 0.01));
            expect(s.camY.abs(), lessThan(h));
            final (x, y) = s.heroAt!;
            expect(x - s.camX, inInclusiveRange(0, worldW), reason: '$id $i');
            expect(y - s.camY, inInclusiveRange(100, 852), reason: '$id $i');
          }
        }
      }
    });

    test('1~3바퀴는 화면이 움직이지 않는다', () {
      for (var lap = 1; lap <= 3; lap++) {
        for (final id in StageId.values) {
          final s = createStage(id, lap, Random(1));
          FinaleBot(s).play(seconds: 20);
          expect((s.camX, s.camY), (0, 0), reason: '$id $lap');
        }
      }
    });

    test('솔리테어: 화살표가 위면 하나 커지고 아래면 하나 작아진다', () {
      final ways = <bool>{};
      for (var i = 0; i < 40; i++) {
        final s = CardsStage(lap: 4 + i % 2, random: Random(i))..time = 0;
        while (s.row < s.rows) {
          final from = s.track[s.row][s.side].rank;
          final good = s.isRight(0) ? 0 : 1;
          expect(s.isRight(1 - good), isFalse, reason: '맞는 카드는 하나');
          final to = s.track[s.row + 1][good].rank;
          expect(to, s.rising ? from % 13 + 1 : (from + 11) % 13 + 1);
          ways.add(s.rising);
          s.hop(good);
          run(s, 0.3);
          s.time = 0;
        }
      }
      expect(ways, {true, false});
    });

    test('지뢰: 5바퀴는 확인한 칸을 잊고, 훑는 동안은 잊지 않는다', () {
      final s = MinesStage(lap: 5, random: Random(2))..time = -100;
      final l = s.middle;
      run(s, 0.5);
      expect(s.scanned, contains((0, l)));
      run(s, 4);
      expect(s.scanned, contains((0, l)), reason: '훑는 동안');
      s.detector = 0;
      run(s, MinesStage.memorySeconds + 0.2);
      expect(s.scanned, isNot(contains((0, l))));
      final four = MinesStage(lap: 4, random: Random(2))..time = -100;
      run(four, 0.5);
      four.detector = 0;
      run(four, 5);
      expect(four.scanned, contains((0, four.middle)));
    });

    test('마지막 판: 어느 빈칸으로 갔어도 닫힌 뒤 남은 칸까지 갈 수 있다', () {
      for (var i = 0; i < 200; i++) {
        final s = LastStage(lap: 4 + i % 2, random: Random(i));
        while (s.isPlaying) {
          // 닫힐 칸을 믿고 가다가, 닫힌 뒤에야 돌아선다.
          final (c, r) = s.fake ?? s.hole;
          s.walkTo(c + 0.5, r + 0.5);
          s.tick(1 / 60);
        }
        expect(s.status, StageStatus.cleared, reason: '$i');
      }
    });

    test('비행기: 옆바람은 밀지만 손가락으로 이길 수 있다', () {
      final s = PlaneStage(lap: 4, random: Random(1));
      while (s.wind == 0) {
        s
          ..time = 1
          ..tick(1 / 60);
      }
      final before = s.x;
      run(s, 0.5);
      expect((s.x - before) * s.wind, greaterThan(0.1));
      for (var i = 0; i < 30; i++) {
        s
          ..pointerMove(0, 0, -s.wind * 4, 0)
          ..tick(1 / 60);
      }
      expect((s.x - before) * s.wind, lessThan(0));
    });

    test('오목: 무거운 돌은 덜 밀린다', () {
      double pushed({required bool heavy}) {
        final s = OmokStage(lap: 4, random: Random(1))..stones.clear();
        final stone = SlideStone(s.x, s.y - 60, heavy: heavy);
        s.stones.add(stone);
        final y = stone.y;
        s.launch((0, 70));
        run(s, 1);
        return y - stone.y;
      }

      expect(pushed(heavy: true), lessThan(pushed(heavy: false) * 0.8));
    });
  });

  group('이어가기', () {
    test('바퀴마다 섞이고, 일곱 스테이지가 한 번씩, 마지막은 늘 마지막 판', () {
      final firsts = <StageId>{};
      final orders = <String>{};
      for (var seed = 0; seed < 300; seed++) {
        final random = Random(seed);
        var r = FinaleRun.start(random);
        firsts.add(r.stage);
        StageId? before;
        for (var lap = 1; lap <= finaleLaps; lap++) {
          orders.add(r.order.join());
          expect(r.stage, isNot(before), reason: '바퀴 사이 같은 스테이지 $seed');
          final seen = <StageId>[];
          for (var i = 1; i <= 8; i++) {
            expect(r.place, i);
            seen.add(r.stage);
            // 어디서 껐다 켜도 순서가 그대로다.
            r = FinaleRun.fromJson(
              jsonDecode(jsonEncode(r.failed().toJson()))
                  as Map<String, Object?>,
            )!;
            if (i == 7) before = r.stage;
            r = r.next(random);
          }
          expect(seen.toSet(), StageId.values.toSet());
          expect(seen.last, StageId.last);
        }
      }
      expect(firsts, hasLength(7));
      expect(orders.length, greaterThan(500));
    });

    test('순서가 없거나 깨진 저장은 섞지 않은 순서로 이어진다', () {
      final names = [for (final s in plainOrder) s.name];
      for (final order in <Object?>[
        null,
        'x',
        <Object?>[],
        [...names.take(6), 'nope'],
        [...names.take(6), names.first],
        [...names.take(6), 'last'],
        [...names, 'blocks'],
        [1, 2, 3, 4, 5, 6, 7],
      ]) {
        final r = FinaleRun.fromJson({
          'lap': 2,
          'stage': 'mines',
          'fails': 0,
          'order': ?order,
        })!;
        expect(r.order, plainOrder, reason: '$order');
        expect(r.reached, 23);
      }
    });

    test('섞지 않은 순서의 번호와 바퀴', () {
      var r = const FinaleRun();
      final seen = <int>[];
      for (var i = 0; i < finaleLaps * 8; i++) {
        seen.add(r.reached);
        r = !r.isLast
            ? r.next(Random(1))
            : FinaleRun(lap: min(finaleLaps, r.lap + 1));
      }
      expect(seen, [
        for (var lap = 1; lap <= finaleLaps; lap++)
          for (var s = 1; s <= 8; s++) lap * 10 + s,
      ]);
      expect(r.lap, finaleLaps);
    });

    test('저장하고 읽으면 같다', () {
      for (var lap = 1; lap <= finaleLaps; lap++) {
        for (final id in StageId.values) {
          for (final fails in [0, 1, 7, 5000]) {
            final r = FinaleRun(lap: lap, stage: id, fails: fails);
            final back = FinaleRun.fromJson(r.toJson())!;
            expect(back.reached, r.reached);
            expect(back.fails, min(99, fails));
          }
        }
      }
    });
  });
}
