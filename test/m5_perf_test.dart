import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/blocks/blocks_engine.dart';
import 'package:game/src/games/merge/merge_engine.dart';
import 'package:game/src/games/mines/mines_engine.dart';
import 'package:game/src/games/omok/omok_ai.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';

/// M5 B-14: 엔진 속도 검사(실제 시간). 느린 CI도 넘도록 기준은 넉넉하다.
/// 기기에서의 60fps 재기는 docs/release.md 의 사용자 단계.
void main() {
  test('블록 엔진: 무작위 입력 + tick(16) 1만 번 < 500ms', () {
    final r = Random(1);
    var e = BlocksEngine(random: Random(2));
    final sw = Stopwatch()..start();
    for (var i = 0; i < 10000; i++) {
      if (e.isOver) e = BlocksEngine(random: Random(i));
      switch (r.nextInt(8)) {
        case 0:
          e.moveLeft();
        case 1:
          e.moveRight();
        case 2:
          e.rotate();
        case 3:
          e.softDrop();
        case 4:
          if (r.nextInt(10) == 0) e.hardDrop();
        default:
          break;
      }
      e.tick(16);
    }
    sw.stop();
    expect(sw.elapsedMilliseconds, lessThan(500));
  });

  test('지뢰 어려움 14×14 첫 열기(퍼짐) 100판 평균 < 5ms', () {
    final sw = Stopwatch()..start();
    var opened = 0;
    for (var g = 0; g < 100; g++) {
      final e = MinesEngine(Difficulty.hard, random: Random(g));
      expect(e.open(e.cols * (e.rows ~/ 2) + e.cols ~/ 2), isTrue);
      opened++;
    }
    sw.stop();
    expect(opened, 100);
    expect(sw.elapsedMicroseconds / 100, lessThan(5000));
  });

  test('숫자 합치기 1만 수 < 500ms', () {
    final r = Random(3);
    var e = MergeEngine(random: Random(4));
    final sw = Stopwatch()..start();
    for (var i = 0; i < 10000; i++) {
      if (e.isOver) e = MergeEngine(random: Random(i));
      e.move(MergeDirection.values[r.nextInt(4)]);
    }
    sw.stop();
    expect(sw.elapsedMilliseconds, lessThan(500));
  });

  test('솔리테어 새 판 + 모든 앞면 카드 autoTarget 100판 < 500ms', () {
    final sw = Stopwatch()..start();
    var asked = 0;
    for (var g = 0; g < 100; g++) {
      final e = SolitaireEngine.deal(Random(g));
      for (var c = 0; c < SolitaireEngine.columnCount; c++) {
        final col = e.column(c);
        for (var i = e.faceDownCount(c); i < col.length; i++) {
          e.autoTarget(SolitaireEngine.column0 + c, i);
          asked++;
        }
      }
    }
    sw.stop();
    expect(asked, 700, reason: '처음 판은 열마다 앞면 1장');
    expect(sw.elapsedMilliseconds, lessThan(500));
  });

  test('오목 쉬움 한 수: 무작위 중반 50판 최대 < 100ms', () {
    final r = Random(5);
    var worst = 0;
    var boards = 0;
    while (boards < 50) {
      final e = OmokEngine();
      final stones = 21 + 2 * r.nextInt(20); // 홀수 → 백 차례
      var ok = true;
      while (e.moveCount < stones) {
        final i = r.nextInt(225);
        if (e.at(i) != Stone.none) continue;
        e.play(i);
        if (e.isOver) {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      boards++;
      final sw = Stopwatch()..start();
      chooseOmokMove(e, Difficulty.easy, Random(boards));
      sw.stop();
      worst = max(worst, sw.elapsedMicroseconds);
    }
    expect(worst, lessThan(100000));
  });
}
