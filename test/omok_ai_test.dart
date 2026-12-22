import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/omok/omok_ai.dart';
import 'package:game/src/games/omok/omok_engine.dart';

import 'support/omok_fixtures.dart';

/// 컴퓨터가 고른 수를 실제로 둬 본 판.
OmokEngine after(OmokEngine e, int m) => e.copy()..play(m);

/// 흩어진 흑 자리(서로 줄이 안 생김, 판 아래쪽).
final List<int> blackSpread = [
  pt(14, 0),
  pt(14, 3),
  pt(14, 6),
  pt(14, 9),
  pt(14, 12),
  pt(12, 1),
  pt(12, 5),
];

/// 무작위로 [stones]개(홀수 → 백 차례)를 둔, 아직 안 끝난 판.
OmokEngine randomMidGame(Random r, int stones) {
  while (true) {
    final e = OmokEngine();
    var ok = true;
    while (e.moveCount < stones) {
      // 가운데에 몰리게: 9×9 안쪽에서 고르고 가끔 판 전체.
      final i = r.nextInt(4) == 0
          ? r.nextInt(225)
          : pt(3 + r.nextInt(9), 3 + r.nextInt(9));
      if (e.at(i) != Stone.none) continue;
      e.play(i);
      if (e.isOver) {
        ok = false;
        break;
      }
    }
    if (ok) return e;
  }
}

void main() {
  test('빈 판이면 가운데, 후보는 돌 둘레 2칸 안 빈칸', () {
    final e = OmokEngine();
    expect(omokCandidates(e), [OmokEngine.center]);
    e.play(pt(0, 0));
    expect(
      omokCandidates(e),
      unorderedEquals([
        for (var r = 0; r <= 2; r++)
          for (var c = 0; c <= 2; c++)
            if (r != 0 || c != 0) pt(r, c),
      ]),
    );
    for (final d in Difficulty.values) {
      final m = chooseOmokMove(e, d, Random(1));
      expect(omokCandidates(e), contains(m));
    }
  });

  test('점수: 내 다섯 > 상대 다섯 막기 > 상대 열린 넷 막기 > 내 막힌 넷', () {
    // 흑 (7,3..6) 막힘 없음(열린 넷 직전), 백 (3,3..6) 왼쪽 막힘.
    final e = position(
      [pt(3, 2), pt(7, 4), pt(7, 5), pt(7, 6), pt(14, 14)],
      [pt(3, 3), pt(3, 4), pt(3, 5), pt(3, 6)],
    );
    // 백 다섯(3,7)이 흑 넷을 막는 칸보다 크다.
    expect(
      omokScore(e, pt(3, 7), Stone.white),
      greaterThan(omokScore(e, pt(7, 7), Stone.white)),
    );
    // 흑 열린 넷이 될 칸 막기(9 × 100,000)가 백 막힌 넷(10 × 10,000)보다 크다.
    final f = position(
      [pt(7, 4), pt(7, 5), pt(7, 6), pt(3, 1)],
      [pt(3, 2), pt(3, 3), pt(3, 4)],
    );
    expect(
      omokScore(f, pt(7, 7), Stone.white),
      greaterThan(omokScore(f, pt(3, 5), Stone.white)),
    );
  });

  group('바로 다섯 만들기(세 난이도)', () {
    final boards = <String, OmokEngine>{
      '가로': position(
        [pt(0, 0), pt(0, 2), pt(0, 4), pt(0, 6), pt(0, 8)],
        [for (var c = 4; c < 8; c++) pt(7, c)],
      ),
      '↘ 대각': position(
        [pt(0, 0), pt(0, 2), pt(0, 4), pt(0, 6), pt(0, 8)],
        [for (var k = 3; k < 7; k++) pt(k, k)],
      ),
      '띈 모양 X X _ X X': position(
        [pt(0, 0), pt(0, 2), pt(0, 4), pt(0, 6), pt(0, 8)],
        [pt(9, 3), pt(9, 4), pt(9, 6), pt(9, 7)],
      ),
      '상대 넷이 있어도 내 다섯 먼저': position(
        [pt(5, 3), pt(5, 4), pt(5, 5), pt(5, 6), pt(0, 14)],
        [pt(9, 3), pt(9, 4), pt(9, 5), pt(9, 6)],
      ),
    };
    boards.forEach((name, e) {
      for (final d in Difficulty.values) {
        test('$name · ${d.name}', () {
          for (var seed = 0; seed < 10; seed++) {
            final m = chooseOmokMove(e, d, Random(seed));
            expect(after(e, m).status, OmokStatus.whiteWon, reason: '$seed');
          }
        });
      }
    });
  });

  group('보통·어려움은 상대 넷을 막는다', () {
    final boards = <String, (OmokEngine, Set<int>)>{
      '막힌 넷': (
        position(
          [pt(7, 3), pt(7, 4), pt(7, 5), pt(7, 6), pt(14, 14)],
          [pt(7, 2), pt(0, 0), pt(0, 3), pt(0, 6)],
        ),
        {pt(7, 7)},
      ),
      '열린 넷(한쪽은 막음)': (
        position(
          [pt(6, 4), pt(6, 5), pt(6, 6), pt(6, 7), pt(14, 14)],
          [pt(0, 0), pt(0, 3), pt(0, 6), pt(0, 9)],
        ),
        {pt(6, 3), pt(6, 8)},
      ),
      '띈 넷 X X _ X X': (
        position(
          [pt(4, 2), pt(4, 3), pt(4, 5), pt(4, 6), pt(14, 14)],
          [pt(0, 0), pt(0, 3), pt(0, 6), pt(0, 9)],
        ),
        {pt(4, 4)},
      ),
      '↗ 넷': (
        position(
          [pt(10, 2), pt(9, 3), pt(8, 4), pt(7, 5), pt(14, 14)],
          [pt(11, 1), pt(0, 3), pt(0, 6), pt(0, 9)],
        ),
        {pt(6, 6)},
      ),
    };
    boards.forEach((name, v) {
      final (e, block) = v;
      for (final d in [Difficulty.normal, Difficulty.hard]) {
        test('$name · ${d.name}', () {
          expect(block, contains(chooseOmokMove(e, d, Random(0))));
        });
      }
    });
  });

  test('어려움: 상대 열린 셋을 막거나 내 열린 넷을 만든다', () {
    final e = position([pt(7, 5), pt(7, 6), pt(7, 7)], [pt(2, 2), pt(2, 12)]);
    final m = chooseOmokMove(e, Difficulty.hard, Random(0));
    expect({pt(7, 3), pt(7, 4), pt(7, 8), pt(7, 9)}, contains(m));

    // 내 셋 + 상대 셋: 내 열린 넷이면 이긴다(상대는 넷까지만).
    final f = position(
      [pt(10, 5), pt(10, 6), pt(10, 7), pt(0, 14)],
      [pt(4, 5), pt(4, 6), pt(4, 7)],
    );
    final n = chooseOmokMove(f, Difficulty.hard, Random(0));
    final g = after(f, n);
    final openFour =
        g.at(pt(4, 4)) == Stone.white || g.at(pt(4, 8)) == Stone.white;
    final blocks = {pt(10, 4), pt(10, 8), pt(10, 3), pt(10, 9)}.contains(n);
    expect(openFour || blocks, isTrue, reason: '$n');
  });

  test('쉬움: 같은 seed면 같은 수, seed가 여럿이면 다섯을 막기도 안 막기도', () {
    final e = position(
      [pt(7, 3), pt(7, 4), pt(7, 5), pt(7, 6), pt(14, 14)],
      [pt(7, 2), pt(0, 0), pt(0, 3), pt(0, 6)],
    );
    var blocked = 0, missed = 0;
    for (var seed = 0; seed < 40; seed++) {
      final a = chooseOmokMove(e, Difficulty.easy, Random(seed));
      final b = chooseOmokMove(e, Difficulty.easy, Random(seed));
      expect(a, b);
      if (a == pt(7, 7)) {
        blocked++;
      } else {
        missed++;
      }
    }
    expect(blocked, greaterThan(0));
    expect(missed, greaterThan(0));
  });

  test('보통·어려움은 결정적(같은 판 같은 수, 무작위와 무관)', () {
    final r = Random(5);
    for (var k = 0; k < 20; k++) {
      final e = randomMidGame(r, 11 + 2 * r.nextInt(15));
      for (final d in [Difficulty.normal, Difficulty.hard]) {
        final a = chooseOmokMove(e, d, Random(1));
        final b = chooseOmokMove(e, d, Random(99));
        expect(a, b);
      }
    }
  });

  test('늘 빈칸을 돌려주고 엔진을 바꾸지 않는다(여러 판 끝까지)', () {
    for (final d in Difficulty.values) {
      final r = Random(d.index + 7);
      for (var game = 0; game < 6; game++) {
        final e = OmokEngine();
        while (!e.isOver) {
          if (e.toPlay == Stone.black) {
            final cands = omokCandidates(e);
            e.play(cands[r.nextInt(cands.length)]);
          } else {
            final before = e.moves;
            final m = chooseOmokMove(e, d, r);
            expect(e.moves, before);
            expect(e.at(m), Stone.none);
            expect(e.play(m), isTrue);
          }
        }
      }
    }
  });

  test('판이 거의 찬 판에서도 빈칸 하나를 찾는다', () {
    final moves = drawFillMoves().take(223).toList();
    final e = OmokEngine.fromJson({'moves': moves})!;
    expect(e.toPlay, Stone.white);
    final empty = {
      for (var i = 0; i < 225; i++)
        if (e.at(i) == Stone.none) i,
    };
    expect(empty.length, 2);
    for (final d in Difficulty.values) {
      expect(empty, contains(chooseOmokMove(e, d, Random(3))));
    }
  });

  test('시간: 어려움 무작위 중반 판 50개(돌 40~120) 평균 < 20ms, 최대 < 100ms', () {
    final r = Random(2026);
    final boards = [
      for (var k = 0; k < 50; k++) randomMidGame(r, 41 + 2 * r.nextInt(40)),
    ];
    // 처음 한 번은 JIT 데우기.
    chooseOmokMove(boards.first, Difficulty.hard, Random(0));
    var total = 0, worst = 0;
    for (final e in boards) {
      final sw = Stopwatch()..start();
      chooseOmokMove(e, Difficulty.hard, Random(0));
      sw.stop();
      final us = sw.elapsedMicroseconds;
      total += us;
      worst = max(worst, us);
    }
    final avgMs = total / boards.length / 1000;
    final worstMs = worst / 1000;
    expect(avgMs, lessThan(20), reason: '평균 ${avgMs.toStringAsFixed(2)}ms');
    expect(
      worstMs,
      lessThan(100),
      reason: '최대 ${worstMs.toStringAsFixed(2)}ms',
    );
  });

  group('M5 B-4 쉬움 = 상대 다섯 막기 정확히 50%', () {
    // 상대(흑) 다섯 위협이 하나: (7,3)~(7,6), 왼쪽은 백이 막음 → (7,7)만 위협.
    OmokEngine oneThreat() => position(
      [pt(7, 3), pt(7, 4), pt(7, 5), pt(7, 6), pt(14, 14)],
      [pt(7, 2), pt(0, 0), pt(0, 3), pt(0, 6)],
    );

    test('위협 칸 하나 × seed 2000개 → 막는 비율 45~55%, 안 막기는 위협 칸이 아님', () {
      final e = oneThreat();
      var blocked = 0;
      for (var seed = 0; seed < 2000; seed++) {
        final m = chooseOmokMove(e, Difficulty.easy, Random(seed));
        final willBlock = Random(seed).nextBool();
        if (willBlock) {
          expect(m, pt(7, 7), reason: 'seed $seed');
          blocked++;
        } else {
          expect(m, isNot(pt(7, 7)), reason: 'seed $seed');
          expect(e.at(m), Stone.none);
        }
      }
      final ratio = blocked / 2000;
      expect(ratio, inInclusiveRange(0.45, 0.55), reason: '$ratio');
    });

    test('위협 칸이 둘(열린 넷)이어도 안 막기 쪽은 둘 다 피한다', () {
      final e = position(
        [pt(7, 3), pt(7, 4), pt(7, 5), pt(7, 6), pt(14, 14)],
        [pt(0, 0), pt(0, 3), pt(0, 6), pt(0, 9)],
      );
      final threats = {pt(7, 2), pt(7, 7)};
      var blocked = 0, missed = 0;
      for (var seed = 0; seed < 400; seed++) {
        final m = chooseOmokMove(e, Difficulty.easy, Random(seed));
        if (Random(seed).nextBool()) {
          expect(threats, contains(m));
          blocked++;
        } else {
          expect(threats, isNot(contains(m)), reason: 'seed $seed');
          missed++;
        }
      }
      expect(blocked, greaterThan(150));
      expect(missed, greaterThan(150));
    });

    test('내가 바로 다섯이면 쉬움도 늘 그 수(상대 위협이 있어도)', () {
      // 백 넷 (3,3)~(3,6) + 흑 위협 (7,7).
      final f = position(
        [pt(7, 3), pt(7, 4), pt(7, 5), pt(7, 6), pt(14, 14), pt(14, 0)],
        [pt(7, 2), pt(3, 3), pt(3, 4), pt(3, 5), pt(3, 6)],
      );
      expect(f.toPlay, Stone.white);
      for (var seed = 0; seed < 200; seed++) {
        final m = chooseOmokMove(f, Difficulty.easy, Random(seed));
        expect({pt(3, 2), pt(3, 7)}, contains(m), reason: 'seed $seed');
      }
    });

    test('위협이 없는 판은 고치기 전과 같은 수(seed 고정)', () {
      final r = Random(77);
      final got = <int>[];
      var boards = 0;
      while (boards < 8) {
        final e = randomMidGame(r, 11 + 2 * r.nextInt(12));
        if (_anyFive(e, Stone.black) || _anyFive(e, Stone.white)) continue;
        boards++;
        for (var seed = 0; seed < 5; seed++) {
          got.add(chooseOmokMove(e, Difficulty.easy, Random(seed)));
        }
      }
      expect(got, _easyBefore);
    });
  });
}

/// 빈칸 하나에 [p]를 두면 다섯 이상이 되는 칸이 있는지(판 전체 훑기).
bool _anyFive(OmokEngine e, Stone p) {
  const n = OmokEngine.size;
  for (var i = 0; i < n * n; i++) {
    if (e.at(i) != Stone.none) continue;
    final r = i ~/ n, c = i % n;
    for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (-1, 1)]) {
      var count = 1;
      for (final s in const [1, -1]) {
        var rr = r + dr * s, cc = c + dc * s;
        while (rr >= 0 &&
            rr < n &&
            cc >= 0 &&
            cc < n &&
            e.at(rr * n + cc) == p) {
          count++;
          rr += dr * s;
          cc += dc * s;
        }
      }
      if (count >= 5) return true;
    }
  }
  return false;
}

/// M5 고치기 전 코드로 잰 값(위협 없는 8판 × seed 0~4).
const List<int> _easyBefore = [
  110,
  110,
  110,
  159,
  110,
  157,
  157,
  157,
  173,
  157,
  130,
  130,
  130,
  115,
  130,
  143,
  143,
  143,
  190,
  143,
  66,
  66,
  66,
  81,
  66,
  139,
  139,
  139,
  83,
  139,
  115,
  115,
  115,
  158,
  115,
  161,
  161,
  161,
  144,
  161,
];
