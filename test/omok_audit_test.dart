// M4 검정: 오목 엔진·컴퓨터를 계획 글만 보고 따로 짠 기준 구현과 무작위로 대조한다.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/omok/omok_ai.dart';
import 'package:game/src/games/omok/omok_engine.dart';

import 'support/omok_fixtures.dart';

const int n = 15;

// ---------------------------------------------------------------------------
// 기준: 2차원 판, 판 전체를 훑어 다섯 이상 줄 찾기(brute force).
// ---------------------------------------------------------------------------

/// 판 [b](0 빈, 1 흑, 2 백)에 [p] 돌의 다섯 이상 줄이 어딘가 있는지.
bool refHasFive(List<List<int>> b, int p) {
  const dirs = [(0, 1), (1, 0), (1, 1), (-1, 1)];
  for (var r = 0; r < n; r++) {
    for (var c = 0; c < n; c++) {
      for (final (dr, dc) in dirs) {
        var k = 0;
        while (k < 5) {
          final rr = r + dr * k, cc = c + dc * k;
          if (rr < 0 || rr >= n || cc < 0 || cc >= n || b[rr][cc] != p) break;
          k++;
        }
        if (k == 5) return true;
      }
    }
  }
  return false;
}

/// [i]를 지나는 [p] 줄(가로→세로→↘→↗ 중 첫 5 이상 방향)의 칸들.
List<int> refLine(List<List<int>> b, int i, int p) {
  final r0 = i ~/ n, c0 = i % n;
  for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (-1, 1)]) {
    final cells = <int>[];
    // 뒤로 끝까지 간 뒤 앞으로 센다.
    var r = r0, c = c0;
    while (r - dr >= 0 &&
        r - dr < n &&
        c - dc >= 0 &&
        c - dc < n &&
        b[r - dr][c - dc] == p) {
      r -= dr;
      c -= dc;
    }
    while (r >= 0 && r < n && c >= 0 && c < n && b[r][c] == p) {
      cells.add(r * n + c);
      r += dr;
      c += dc;
    }
    if (cells.length >= 5) return cells..sort();
  }
  return const [];
}

List<List<int>> boardOf(OmokEngine e) => [
  for (var r = 0; r < n; r++)
    [
      for (var c = 0; c < n; c++)
        switch (e.at(r * n + c)) {
          Stone.none => 0,
          Stone.black => 1,
          Stone.white => 2,
        },
    ],
];

/// 무작위 판(끝나지 않은, 흑 차례 또는 백 차례). 다섯이 생기는 수는 피한다.
OmokEngine randomPosition(Random rnd, int stones, {bool clustered = true}) {
  final e = OmokEngine();
  var guard = 0;
  while (e.moveCount < stones && guard++ < 5000) {
    int i;
    if (clustered && e.moveCount > 0) {
      final base = e.moves[rnd.nextInt(e.moveCount)];
      final r = (base ~/ n + rnd.nextInt(5) - 2).clamp(0, n - 1);
      final c = (base % n + rnd.nextInt(5) - 2).clamp(0, n - 1);
      i = r * n + c;
    } else {
      i = rnd.nextInt(225);
    }
    if (e.at(i) != Stone.none) continue;
    final probe = e.copy()..play(i);
    if (probe.isOver) continue;
    e.play(i);
  }
  return e;
}

// ---------------------------------------------------------------------------
// 기준 컴퓨터: 계획 B-7 글대로 따로 짠다.
// ---------------------------------------------------------------------------

int refDir(List<List<int>> b, int r0, int c0, int p, int dr, int dc) {
  var cnt = 1, open = 0;
  for (final s in const [-1, 1]) {
    var r = r0 + dr * s, c = c0 + dc * s;
    while (r >= 0 && r < n && c >= 0 && c < n && b[r][c] == p) {
      cnt++;
      r += dr * s;
      c += dc * s;
    }
    if (r >= 0 && r < n && c >= 0 && c < n && b[r][c] == 0) open++;
  }
  if (cnt >= 5) return 1000000;
  const t = {
    4: [0, 10000, 100000],
    3: [0, 300, 5000],
    2: [0, 30, 200],
    1: [0, 2, 10],
  };
  return t[cnt]![open];
}

int refSide(List<List<int>> b, int i, int p) {
  var s = 0;
  for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (-1, 1)]) {
    s += refDir(b, i ~/ n, i % n, p, dr, dc);
  }
  return s;
}

int refScore(List<List<int>> b, int i, int me) {
  final r = i ~/ n, c = i % n;
  return 10 * refSide(b, i, me) +
      9 * refSide(b, i, 3 - me) +
      (7 - max((r - 7).abs(), (c - 7).abs()));
}

List<int> refCands(List<List<int>> b) {
  final out = <int>[];
  var any = false;
  for (var i = 0; i < 225; i++) {
    if (b[i ~/ n][i % n] != 0) any = true;
  }
  if (!any) return [112];
  for (var i = 0; i < 225; i++) {
    final r = i ~/ n, c = i % n;
    if (b[r][c] != 0) continue;
    var near = false;
    for (var rr = r - 2; rr <= r + 2 && !near; rr++) {
      for (var cc = c - 2; cc <= c + 2; cc++) {
        if (rr >= 0 && rr < n && cc >= 0 && cc < n && b[rr][cc] != 0) {
          near = true;
          break;
        }
      }
    }
    if (near) out.add(i);
  }
  return out;
}

bool refFive(List<List<int>> b, int i, int p) {
  for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (-1, 1)]) {
    if (refDir(b, i ~/ n, i % n, p, dr, dc) >= 1000000) return true;
  }
  return false;
}

int refChoose(OmokEngine e, Difficulty d, Random random) {
  final b = boardOf(e);
  final cands = refCands(b);
  final ranked = [for (final i in cands) (i, refScore(b, i, 2))]
    ..sort((x, y) => x.$2 != y.$2 ? y.$2 - x.$2 : x.$1 - y.$1);
  for (final (i, _) in ranked) {
    if (refFive(b, i, 2)) return i;
  }
  int? block;
  for (final (i, _) in ranked) {
    if (refFive(b, i, 1)) {
      block = i;
      break;
    }
  }
  switch (d) {
    case Difficulty.easy:
      if (block != null) {
        if (random.nextBool()) return block;
        final rest = [
          for (final (i, _) in ranked)
            if (!refFive(b, i, 1)) i,
        ];
        if (rest.isEmpty) return block;
        return rest[random.nextInt(min(3, rest.length))];
      }
      return ranked[random.nextInt(min(3, ranked.length))].$1;
    case Difficulty.normal:
      return ranked.first.$1;
    case Difficulty.hard:
      if (block != null) return block;
      int? best, bestV;
      for (final (m, s) in ranked.take(12)) {
        final nb = [for (final row in b) List.of(row)];
        nb[m ~/ n][m % n] = 2;
        var reply = 0;
        for (final j in refCands(nb)) {
          reply = max(reply, refScore(nb, j, 1));
        }
        final v = 5 * s - 4 * reply;
        if (bestV == null || v > bestV || (v == bestV && m < best!)) {
          bestV = v;
          best = m;
        }
      }
      return best!;
  }
}

void main() {
  test('엔진 ↔ 기준(판 전체 훑기): 무작위 400판을 끝까지, 매 수 승패·비김·이긴 줄·차례', () {
    final rnd = Random(1);
    var blackWins = 0, whiteWins = 0, longLines = 0;
    for (var g = 0; g < 400; g++) {
      final e = OmokEngine();
      final b = List.generate(n, (_) => List.filled(n, 0));
      // 한 줄로 몰리게 무작위를 좁힌 판도 섞는다(긴 줄·장목이 자주 나옴).
      final narrow = g % 3 == 0;
      while (!e.isOver) {
        int i;
        // 좁힌 줄(5~9행)이 다 차면 판 전체에서 고른다(끝없는 반복 방지).
        final narrowFull = [for (var k = 5 * n; k < 10 * n; k++) e.at(k)]
            .every((x) => x != Stone.none);
        if (narrow && !narrowFull) {
          final r = 5 + rnd.nextInt(5);
          i = r * n + rnd.nextInt(n);
        } else {
          i = rnd.nextInt(225);
        }
        if (e.at(i) != Stone.none) {
          expect(e.play(i), isFalse);
          continue;
        }
        final p = e.toPlay == Stone.black ? 1 : 2;
        expect(e.play(i), isTrue);
        b[i ~/ n][i % n] = p;
        final five = refHasFive(b, p);
        // 다섯이 생겼다면 방금 둔 돌을 지나야 한다(앞에서 끝났을 테니).
        if (five) {
          expect(
            e.status,
            p == 1 ? OmokStatus.blackWon : OmokStatus.whiteWon,
            reason: 'g $g',
          );
          final line = refLine(b, i, p);
          expect(e.winLine, line);
          if (line.length > 5) longLines++;
          p == 1 ? blackWins++ : whiteWins++;
        } else if (e.moveCount == 225) {
          expect(e.status, OmokStatus.draw);
        } else {
          expect(e.status, OmokStatus.playing);
          expect(e.winLine, isEmpty);
          expect(e.toPlay, p == 1 ? Stone.white : Stone.black);
        }
      }
      // 끝난 판: 더 둘 수 없고 되돌리기도 없다.
      for (var i = 0; i < 225; i++) {
        expect(e.play(i), isFalse);
      }
      expect(e.undoPair(), isFalse);
      expect(OmokEngine.fromJson(e.toJson()), isNull, reason: '끝난 판 부활 없음');
    }
    expect(blackWins, greaterThan(0));
    expect(whiteWins, greaterThan(0));
    expect(longLines, greaterThan(0), reason: '장목(6 이상) 경우를 지나감');
  });

  test('모든 자리·방향의 5~9 줄(가장자리·모서리 포함): 마지막 돌에서 정확히 이김, 넷까지는 아님', () {
    const dirs = [(0, 1), (1, 0), (1, 1), (-1, 1)];
    var cases = 0;
    for (final (dr, dc) in dirs) {
      for (var len = 5; len <= 9; len++) {
        for (var r = 0; r < n; r++) {
          for (var c = 0; c < n; c++) {
            final er = r + dr * (len - 1), ec = c + dc * (len - 1);
            if (er < 0 || er >= n || ec < 0 || ec >= n) continue;
            final line = [
              for (var k = 0; k < len; k++) (r + dr * k) * n + c + dc * k,
            ];
            for (final who in [Stone.black, Stone.white]) {
              // 줄 돌은 가운데를 마지막에 둔다(양쪽이 넷 이하로 떨어져 있게).
              final mid = len ~/ 2;
              final order = [
                for (var k = 0; k < len; k++)
                  if (k != mid) line[k],
                line[mid],
              ];
              // 상대 돌: 줄에서 멀리, 다섯이 안 되게 흩어 둔다.
              final others = <int>[];
              for (var i = 0; i < 225 && others.length < len + 1; i++) {
                final ir = i ~/ n, ic = i % n;
                final far = line.every(
                  (x) => max((x ~/ n - ir).abs(), (x % n - ic).abs()) >= 2,
                );
                if (far && (ir + ic * 3) % 7 == 0) others.add(i);
              }
              final e = OmokEngine();
              if (who == Stone.white) e.play(others.removeLast());
              for (var k = 0; k < order.length; k++) {
                expect(e.toPlay, who);
                expect(e.play(order[k]), isTrue);
                final last = k == order.length - 1;
                // len 5에서 가운데를 빼면 2+2라 넷까지는 이기지 않는다.
                // len > 5면 한쪽이 4를 넘어 일찍 이길 수 있으므로 5일 때만 엄격하게.
                if (!last && len == 5) expect(e.isOver, isFalse);
                if (e.isOver) {
                  expect(
                    e.status,
                    who == Stone.black
                        ? OmokStatus.blackWon
                        : OmokStatus.whiteWon,
                  );
                  expect(e.winLine.length, greaterThanOrEqualTo(5));
                  for (final x in e.winLine) {
                    expect(e.at(x), who);
                  }
                  break;
                }
                expect(e.play(others.removeLast()), isTrue);
                expect(e.isOver, isFalse, reason: '상대 돌은 다섯을 만들지 않음');
              }
              expect(e.isOver, isTrue, reason: '줄 $len $dr,$dc ($r,$c)');
              if (len <= 9 && e.winLine.length == len) {
                expect(e.winLine, [...line]..sort());
              }
              cases++;
            }
          }
        }
      }
    }
    expect(cases, greaterThan(3000));
  });

  test('비김: 다섯 없는 꽉 찬 판 무늬 + 무작위 순서 200개 → 225번째 흑 수에서 draw', () {
    final rnd = Random(9);
    final moves = drawFillMoves();
    final black = [for (var k = 0; k < moves.length; k += 2) moves[k]];
    final white = [for (var k = 1; k < moves.length; k += 2) moves[k]];
    for (var t = 0; t < 200; t++) {
      final bl = List.of(black)..shuffle(rnd);
      final wh = List.of(white)..shuffle(rnd);
      final e = OmokEngine();
      final seq = interleave(bl, wh);
      for (var k = 0; k < seq.length; k++) {
        expect(e.play(seq[k]), isTrue);
        if (k < 224) expect(e.status, OmokStatus.playing);
      }
      expect(e.status, OmokStatus.draw);
      expect(e.winLine, isEmpty);
      // 224수 저장은 살아나고, 225수는 null.
      expect(OmokEngine.fromJson({'moves': seq.sublist(0, 224)}), isNotNull);
      expect(OmokEngine.fromJson({'moves': seq}), isNull);
    }
  });

  test('컴퓨터 ↔ 기준 컴퓨터: 무작위 판 1500개 × 세 난이도 × seed — 같은 수(쉬움은 무작위 호출 순서까지)', () {
    final rnd = Random(21);
    for (var t = 0; t < 1500; t++) {
      var e = randomPosition(rnd, 1 + rnd.nextInt(70), clustered: t % 4 != 0);
      if (e.toPlay == Stone.black) {
        // 백 차례로 맞춘다.
        final c = omokCandidates(e);
        final probe = e.copy()..play(c[rnd.nextInt(c.length)]);
        if (probe.isOver) continue;
        e = probe;
      }
      for (final d in Difficulty.values) {
        final seed = t * 3 + d.index;
        final before = List.of(e.moves);
        final a = chooseOmokMove(e, d, Random(seed));
        final b = refChoose(e, d, Random(seed));
        expect(a, b, reason: 't $t $d');
        expect(e.moves, before, reason: '엔진을 바꾸지 않음');
        expect(e.at(a), Stone.none);
        expect(chooseOmokMove(e, d, Random(seed)), a, reason: '결정적');
      }
    }
  });

  test('바로 다섯 만들기는 모든 난이도·모든 seed가 고르고, 막기는 보통·어려움이 늘, 쉬움은 50% 이상(가끔 놓침)', () {
    final rnd = Random(5);
    var made = 0, blocked = 0, easyBlock = 0, easyNoBlock = 0;
    for (var t = 0; t < 3000; t++) {
      final e = randomPosition(rnd, 6 + rnd.nextInt(80));
      if (e.toPlay == Stone.black) {
        final c = omokCandidates(e);
        final i = c[rnd.nextInt(c.length)];
        if ((e.copy()..play(i)).isOver) continue;
        e.play(i);
      }
      final b = boardOf(e);
      final empties = [
        for (var i = 0; i < 225; i++)
          if (e.at(i) == Stone.none) i,
      ];
      final wins = [
        for (final i in empties)
          if (refFive(b, i, 2)) i,
      ];
      final threats = [
        for (final i in empties)
          if (refFive(b, i, 1)) i,
      ];
      if (wins.isEmpty && threats.isEmpty) continue;
      for (final d in Difficulty.values) {
        for (var s = 0; s < 6; s++) {
          final m = chooseOmokMove(e, d, Random(t * 31 + s));
          if (wins.isNotEmpty) {
            expect(wins, contains(m), reason: '이기는 수를 놓침 $d');
            made++;
          } else if (d == Difficulty.easy) {
            threats.contains(m) ? easyBlock++ : easyNoBlock++;
          } else {
            expect(threats, contains(m), reason: '막기 놓침 $d');
            blocked++;
          }
        }
      }
    }
    expect(made, greaterThan(100));
    expect(blocked, greaterThan(100));
    expect(easyBlock, greaterThan(0));
    expect(easyNoBlock, greaterThan(0));
    final ratio = easyBlock / (easyBlock + easyNoBlock);
    // M5 B-4: 50%는 막고, 나머지 50%는 위협 칸을 모두 뺀 위 3개 중 무작위.
    // 위협 칸 말고 둘 곳이 없을 때만 막으므로 거의 정확히 반반.
    expect(ratio, inInclusiveRange(0.4, 0.6), reason: '쉬움 막기 비율 $ratio');
  });

  test('컴퓨터끼리 무작위 대국 300판: 늘 빈칸, 판이 거의 찼을 때도, 끝까지 예외 없음', () {
    for (var g = 0; g < 300; g++) {
      final e = OmokEngine();
      final rnd = Random(g);
      final dw = Difficulty.values[g % 3];
      while (!e.isOver) {
        int m;
        if (e.toPlay == Stone.white) {
          m = chooseOmokMove(e, dw, rnd);
        } else {
          final c = omokCandidates(e);
          m = c[rnd.nextInt(c.length)];
        }
        expect(e.at(m), Stone.none);
        expect(e.play(m), isTrue);
      }
    }
    // 빈칸 1~3개만 남은 판(다섯 없는 무늬에서 빼기).
    final full = drawFillMoves();
    for (final keep in [222, 223]) {
      final e = OmokEngine.fromJson({'moves': full.sublist(0, keep)});
      if (e == null) continue;
      if (e.toPlay != Stone.white) continue;
      for (final d in Difficulty.values) {
        final m = chooseOmokMove(e, d, Random(1));
        expect(e.at(m), Stone.none);
      }
    }
  });

  test('시간: 어려움 무작위 중반 판 200개(돌 40~120) 한 수 평균 < 20ms, 최대 < 100ms', () {
    final rnd = Random(8);
    final times = <int>[];
    for (var t = 0; t < 200; t++) {
      final e = randomPosition(rnd, 40 + rnd.nextInt(81), clustered: t.isEven);
      if (e.toPlay == Stone.black) continue;
      final sw = Stopwatch()..start();
      chooseOmokMove(e, Difficulty.hard, Random(t));
      times.add(sw.elapsedMicroseconds);
    }
    final avg = times.reduce((a, b) => a + b) / times.length / 1000;
    final worst = times.reduce(max) / 1000;
    expect(avg, lessThan(20), reason: '평균 $avg ms');
    expect(worst, lessThan(100), reason: '최대 $worst ms');
  });

  test('fromJson 퍼징 20000번: 예외 없음, 살아난 판은 안 끝났고 같은 수 목록', () {
    final rnd = Random(4);
    for (var t = 0; t < 20000; t++) {
      final len = rnd.nextInt(30);
      final raw = <Object?>[
        for (var k = 0; k < len; k++)
          switch (rnd.nextInt(20)) {
            0 => -1,
            1 => 225,
            2 => 'a',
            3 => 1.0,
            4 => null,
            _ => rnd.nextInt(225),
          },
      ];
      final json = rnd.nextInt(10) == 0
          ? (rnd.nextBool() ? raw : {'moves': 'x'})
          : {'moves': raw};
      OmokEngine? e;
      expect(() => e = OmokEngine.fromJson(json), returnsNormally);
      if (e != null) {
        expect(e!.isOver, isFalse);
        expect(e!.moves, raw);
        expect(raw.toSet().length, raw.length);
      }
    }
  });
}
