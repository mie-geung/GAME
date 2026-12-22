// M3 검정: 숫자 합치기 엔진을 따로 짠 기준 구현(한 줄 합치기 + 판 돌리기)과 무작위로 대조한다.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/merge/merge_engine.dart';

/// 기준: 왼쪽으로 한 줄 밀기(0 빼기 → 앞에서부터 같은 짝 합치기 → 0 채우기).
(List<int>, int) refLine(List<int> row) {
  final xs = row.where((v) => v != 0).toList();
  final out = <int>[];
  var gained = 0;
  var i = 0;
  while (i < xs.length) {
    if (i + 1 < xs.length && xs[i] == xs[i + 1]) {
      out.add(xs[i] * 2);
      gained += xs[i] * 2;
      i += 2;
    } else {
      out.add(xs[i]);
      i++;
    }
  }
  while (out.length < 4) {
    out.add(0);
  }
  return (out, gained);
}

/// 판을 시계 방향으로 90° 돌린다.
List<int> rotate(List<int> g) => [
  for (var r = 0; r < 4; r++)
    for (var c = 0; c < 4; c++) g[(3 - c) * 4 + r],
];

List<int> rotateTimes(List<int> g, int k) {
  var x = g;
  for (var i = 0; i < k % 4; i++) {
    x = rotate(x);
  }
  return x;
}

/// 기준 한 수: 판을 돌려 왼쪽으로 민 뒤 되돌린다.
(List<int>, int) refMove(List<int> g, MergeDirection d) {
  // 시계 방향 k번 돌리면 그 방향이 왼쪽이 되는 k.
  final k = switch (d) {
    MergeDirection.left => 0,
    MergeDirection.down => 1,
    MergeDirection.right => 2,
    MergeDirection.up => 3,
  };
  final r = rotateTimes(g, k);
  final out = <int>[];
  var gained = 0;
  for (var row = 0; row < 4; row++) {
    final (line, s) = refLine(r.sublist(row * 4, row * 4 + 4));
    out.addAll(line);
    gained += s;
  }
  return (rotateTimes(out, 4 - k), gained);
}

bool refCanMove(List<int> g) => MergeDirection.values.any(
  (d) => !const ListEquality().equals(refMove(g, d).$1, g),
);

class ListEquality {
  const ListEquality();
  bool equals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// 기준 엔진(무작위 호출 순서는 계획 B-6: 빈칸 고르기 → 값).
class RefMerge {
  RefMerge(this.rnd) {
    spawn();
    spawn();
  }
  final Random rnd;
  List<int> g = List.filled(16, 0);
  int score = 0;
  bool target = false;
  bool over = false;
  (List<int>, int, bool)? prev;

  void spawn() {
    final empties = [
      for (var i = 0; i < 16; i++)
        if (g[i] == 0) i,
    ];
    if (empties.isEmpty) return;
    final at = empties[rnd.nextInt(empties.length)];
    g[at] = rnd.nextInt(10) == 0 ? 4 : 2;
  }

  bool move(MergeDirection d) {
    if (over) return false;
    final (next, gained) = refMove(g, d);
    if (const ListEquality().equals(next, g)) return false;
    prev = (List.of(g), score, target);
    g = next;
    score += gained;
    if (g.any((v) => v >= 2048)) target = true;
    spawn();
    over = !refCanMove(g);
    return true;
  }

  bool undo() {
    final p = prev;
    if (p == null || over) return false;
    g = List.of(p.$1);
    score = p.$2;
    target = p.$3;
    prev = null;
    return true;
  }
}

List<int> valuesOf(MergeEngine e) => [
  for (var i = 0; i < 16; i++) e.valueAt(i),
];

MergeEngine engineWith(List<int> grid, {int score = 0, int seed = 0}) =>
    MergeEngine.fromJson({
      'grid': grid,
      'score': score,
      'target': false,
    }, random: Random(seed))!;

final Map<String, int> coverage = {};
void hit(String k) => coverage[k] = (coverage[k] ?? 0) + 1;

void main() {
  group('한 줄 규칙 ↔ 기준', () {
    test('값 {0,2,4,8} 네 칸 줄 256가지 × 4방향 × 다른 줄 무작위: 판·점수·움직임 같음', () {
      const vals = [0, 2, 4, 8];
      final rnd = Random(7);
      for (var a = 0; a < 256; a++) {
        final line = [for (var k = 0; k < 4; k++) vals[(a >> (2 * k)) & 3]];
        for (final d in MergeDirection.values) {
          for (var rep = 0; rep < 4; rep++) {
            // 줄을 판의 rep번째 줄(방향에 맞는 축)에 넣고, 나머지는 빈칸.
            final g = List.filled(16, 0);
            final idx = MergeEngine.lines(d)[rep];
            for (var j = 0; j < 4; j++) {
              g[idx[j]] = line[j];
            }
            // 다른 칸에 무작위 타일 하나(같은 줄이 아닌 곳)를 더해 판이 비지 않게.
            final other = MergeEngine.lines(d)[(rep + 1) % 4];
            g[other[rnd.nextInt(4)]] = 2;
            final e = engineWith(g, seed: a);
            final (want, gained) = refMove(g, d);
            final moved = !const ListEquality().equals(want, g);
            final m = e.move(d);
            if (!moved) {
              expect(m, isNull);
              expect(valuesOf(e), g);
              expect(e.canUndo, isFalse);
              hit('안 움직임');
              continue;
            }
            hit('움직임');
            expect(m, isNotNull);
            expect(m!.gained, gained);
            expect(e.score, gained);
            // 새 타일 한 개를 빼면 기준 결과와 같다.
            final got = valuesOf(e);
            final s = m.spawned!;
            expect(want[s.at], 0, reason: '새 타일은 빈칸에만');
            got[s.at] = 0;
            expect(got, want, reason: '$line $d');
          }
        }
      }
      expect(coverage['안 움직임'], greaterThan(0));
      expect(coverage['움직임'], greaterThan(0));
    });

    test('표준 사례 표(계획 B-6) × 4방향 — 판을 돌려 같은 결과', () {
      final cases = <(List<int>, List<int>, int)>[
        ([2, 2, 2, 2], [4, 4, 0, 0], 8),
        ([2, 2, 2, 0], [4, 2, 0, 0], 4),
        ([4, 4, 8, 0], [8, 8, 0, 0], 8),
        ([2, 2, 4, 4], [4, 8, 0, 0], 12),
        ([2, 0, 0, 2], [4, 0, 0, 0], 4),
        ([8, 0, 8, 8], [16, 8, 0, 0], 16),
        ([0, 0, 0, 2], [2, 0, 0, 0], 0),
        ([4, 2, 2, 0], [4, 4, 0, 0], 4),
        ([2, 2, 0, 4], [4, 4, 0, 0], 4),
        ([16, 8, 8, 16], [16, 16, 16, 0], 16),
      ];
      for (final (input, want, score) in cases) {
        for (final d in MergeDirection.values) {
          final g = List.filled(16, 0);
          final idx = MergeEngine.lines(d)[0];
          for (var j = 0; j < 4; j++) {
            g[idx[j]] = input[j];
          }
          final e = engineWith(g);
          final m = e.move(d)!;
          expect(m.gained, score);
          for (var j = 0; j < 4; j++) {
            if (m.spawned?.at == idx[j]) continue;
            expect(e.valueAt(idx[j]), want[j], reason: '$input $d $j');
          }
        }
      }
      // 움직임 없음.
      for (final d in MergeDirection.values) {
        final g = List.filled(16, 0);
        final idx = MergeEngine.lines(d)[0];
        const input = [2, 4, 2, 4];
        for (var j = 0; j < 4; j++) {
          g[idx[j]] = input[j];
        }
        expect(engineWith(g).move(d), isNull);
      }
    });
  });

  group('엔진 ↔ 기준 엔진 전체 판 무작위 대조', () {
    test('400 seed × 최대 3000수(밀기 4방향 + 되돌리기): 판·점수·목표·끝·undo 모두 같음', () {
      for (var seed = 0; seed < 400; seed++) {
        final e = MergeEngine(random: Random(seed));
        final r = RefMerge(Random(seed));
        final pick = Random(seed + 1000);
        expect(valuesOf(e), r.g, reason: 'seed $seed 시작');
        expect(valuesOf(e).where((v) => v != 0).length, 2);
        for (var step = 0; step < 3000; step++) {
          final k = pick.nextInt(12);
          if (k == 0) {
            final a = e.undo();
            final b = r.undo();
            expect(a, b, reason: 'seed $seed step $step undo');
            hit(a ? 'undo 성공' : 'undo 무시');
            if (a) expect(e.canUndo, isFalse);
          } else {
            final d = MergeDirection.values[k % 4];
            final before = valuesOf(e);
            final oldIds = {
              for (var i = 0; i < 16; i++)
                if (e.tileAt(i) != null) e.tileAt(i)!.id: i,
            };
            final m = e.move(d);
            final moved = r.move(d);
            expect(m != null, moved, reason: 'seed $seed step $step move');
            if (m != null) {
              hit('수');
              if (m.merged.isNotEmpty) hit('합침');
              if (m.merged.length >= 2) hit('한 수에 여러 합침');
              if (m.reachedTarget) hit('목표');
              checkMoveConsistency(m, before, oldIds, valuesOf(e));
              expect(m.isOver, e.isOver);
              expect(m.gained, greaterThanOrEqualTo(0));
            } else {
              hit('안 움직임');
            }
          }
          expect(valuesOf(e), r.g, reason: 'seed $seed step $step');
          expect(e.score, r.score);
          expect(e.targetReached, r.target);
          expect(e.isOver, r.over);
          expect(e.canUndo, r.prev != null && !r.over);
          expect(e.maxTile, r.g.reduce(max));
          if (e.isOver) {
            hit('끝');
            expect(refCanMove(valuesOf(e)), isFalse);
            for (final d in MergeDirection.values) {
              expect(e.move(d), isNull);
            }
            expect(e.undo(), isFalse);
            // 끝난 판은 저장에서 살아나지 않는다.
            expect(MergeEngine.fromJson(e.toJson(), random: Random(0)), isNull);
            break;
          }
          // 왕복해도 같은 판·점수·되돌리기.
          if (step % 97 == 0) {
            final back = MergeEngine.fromJson(
              jsonDecode(jsonEncode(e.toJson())),
              random: Random(0),
            )!;
            expect(valuesOf(back), valuesOf(e));
            expect(back.score, e.score);
            expect(back.canUndo, e.canUndo);
            expect(back.targetReached, e.targetReached);
          }
        }
      }
      for (final k in [
        '수',
        '합침',
        '한 수에 여러 합침',
        'undo 성공',
        'undo 무시',
        '안 움직임',
        '끝',
      ]) {
        expect(coverage[k] ?? 0, greaterThan(0), reason: k);
      }
    });

    test('목표는 한 판에 한 번만(reachedTarget), 그 뒤에도 계속 둘 수 있다', () {
      // 1024 두 개를 합치면 목표. 그 뒤 다시 2048 이상을 만들어도 reachedTarget false.
      final e = engineWith([
        1024, 1024, 0, 0, //
        1024, 1024, 0, 0,
        0, 0, 0, 0,
        0, 0, 0, 0,
      ]);
      final first = e.move(MergeDirection.left)!;
      expect(first.reachedTarget, isTrue);
      expect(e.targetReached, isTrue);
      final second = e.move(MergeDirection.up);
      expect(second, isNotNull);
      expect(second!.reachedTarget, isFalse);
      expect(e.maxTile, 4096);
      // 되돌리면 목표 전 상태로(target false) → 다시 만들면 다시 한 번 알림.
      expect(e.undo(), isTrue);
      expect(e.targetReached, isTrue, reason: 'undo는 직전 한 수만(첫 수 뒤 상태)');
    });

    test('되돌려서 목표 전으로 가면 targetReached도 false로 돌아간다', () {
      final e = engineWith([
        1024, 1024, 0, 0, //
        0, 0, 0, 0,
        0, 0, 0, 0,
        0, 0, 0, 0,
      ]);
      expect(e.move(MergeDirection.left)!.reachedTarget, isTrue);
      expect(e.undo(), isTrue);
      expect(e.targetReached, isFalse);
      expect(e.move(MergeDirection.left)!.reachedTarget, isTrue);
    });
  });

  group('새 타일 분포', () {
    test('첫 타일 자리는 16칸 고르게, 값 4는 10%±1.5% (20000판)', () {
      const n = 20000;
      final pos = List.filled(16, 0);
      var fours = 0, total = 0;
      for (var s = 0; s < n; s++) {
        final rnd = Random(s);
        // 엔진과 같은 순서로 첫 타일 자리를 미리 계산해 엔진 판에서 확인한다.
        final at = rnd.nextInt(16);
        final e = MergeEngine(random: Random(s));
        expect(e.valueAt(at), isNot(0));
        pos[at]++;
        for (var i = 0; i < 16; i++) {
          final v = e.valueAt(i);
          if (v == 0) continue;
          expect(v == 2 || v == 4, isTrue);
          total++;
          if (v == 4) fours++;
        }
      }
      final ratio = fours / total;
      expect(ratio, closeTo(0.10, 0.015));
      // 카이제곱(자유도 15): 99.9% 임계값 37.7.
      final expected = n / 16;
      final chi = pos.fold<double>(
        0,
        (s, c) => s + (c - expected) * (c - expected) / expected,
      );
      expect(chi, lessThan(37.7));
    });

    test('수 뒤 새 타일은 그 순간의 빈칸 중 고르게(빈칸 3개 판 30000번)', () {
      // 왼쪽으로 밀면 움직이는 판: 오른쪽 열 끝 3칸이 빈칸이 되도록.
      final counts = <int, int>{};
      for (var s = 0; s < 30000; s++) {
        final e = engineWith([
          2, 4, 8, 16, //
          4, 8, 16, 32,
          8, 16, 32, 64,
          0, 0, 128, 0,
        ], seed: s);
        final m = e.move(MergeDirection.left)!;
        counts[m.spawned!.at] = (counts[m.spawned!.at] ?? 0) + 1;
      }
      // 민 뒤 빈칸: 13, 14, 15.
      expect(counts.keys.toSet(), {13, 14, 15});
      for (final c in counts.values) {
        expect(c, closeTo(10000, 400));
      }
    });
  });

  group('끝 판정', () {
    test('무작위 가득 찬 판 5000개: 엔진 isOver = 기준(4방향 모두 안 움직임)', () {
      final rnd = Random(5);
      var overs = 0;
      for (var k = 0; k < 5000; k++) {
        final g = [for (var i = 0; i < 16; i++) 2 << rnd.nextInt(4)];
        expect(MergeEngine.canMoveGrid(g), refCanMove(g), reason: '$g');
        if (!refCanMove(g)) overs++;
      }
      expect(overs, greaterThan(0));
    });
  });

  group('저장 퍼징', () {
    test('무작위로 망가뜨린 state 20000개: 던지지 않고, 살린 판은 움직일 수 있다', () {
      final rnd = Random(9);
      final base = MergeEngine(random: Random(1));
      base.move(MergeDirection.left) ?? base.move(MergeDirection.right);
      final json = base.toJson();
      final bads = <Object?>[
        null,
        -1,
        0,
        3,
        2.0,
        'x',
        true,
        <Object?>[],
        List.filled(16, 0),
        List.filled(15, 2),
        List.filled(17, 2),
        List.filled(16, 262144),
        <String, Object?>{},
        4294967296,
      ];
      var revived = 0;
      for (var k = 0; k < 20000; k++) {
        final m = jsonDecode(jsonEncode(json)) as Map<String, Object?>;
        final key = const ['grid', 'score', 'target', 'prev'][rnd.nextInt(4)];
        final roll = rnd.nextInt(3);
        if (roll == 0) {
          m[key] = bads[rnd.nextInt(bads.length)];
        } else if (roll == 1 && m['grid'] is List) {
          (m['grid'] as List)[rnd.nextInt(16)] = bads[rnd.nextInt(bads.length)];
        } else if (m['prev'] is Map) {
          (m['prev'] as Map)['grid'] = bads[rnd.nextInt(bads.length)];
        }
        final e = MergeEngine.fromJson(m, random: Random(k));
        if (e == null) continue;
        revived++;
        final g = valuesOf(e);
        expect(g.any((v) => v != 0), isTrue);
        expect(refCanMove(g), isTrue);
        expect(e.isOver, isFalse);
        expect(e.score, inInclusiveRange(0, MergeEngine.maxScore));
        if (e.canUndo) {
          expect(e.undo(), isTrue);
          expect(valuesOf(e).any((v) => v != 0), isTrue);
        }
      }
      expect(revived, greaterThan(0));
    });
  });
}

/// MergeMove가 판 변화와 맞는지: 모든 옛 타일이 slides에 한 번씩, 합친 자리에는 두 개가 모이고,
/// 새 타일을 빼면 결과 판과 같다.
void checkMoveConsistency(
  MergeMove m,
  List<int> before,
  Map<int, int> oldIds,
  List<int> after,
) {
  final ids = [for (final s in m.slides) s.id];
  expect(ids.toSet().length, ids.length, reason: 'slides id 중복');
  expect(ids.toSet(), oldIds.keys.toSet(), reason: '모든 옛 타일이 slides에');
  for (final s in m.slides) {
    expect(oldIds[s.id], s.from);
  }
  final rebuilt = List.filled(16, 0);
  final toCount = <int, int>{};
  for (final s in m.slides) {
    toCount[s.to] = (toCount[s.to] ?? 0) + 1;
  }
  final mergedAt = {for (final x in m.merged) x.at: x.value};
  for (final e in toCount.entries) {
    if (mergedAt.containsKey(e.key)) {
      expect(e.value, 2, reason: '합친 자리에는 옛 타일 둘');
    } else {
      expect(e.value, 1, reason: '한 자리에 옛 타일 하나');
      final s = m.slides.firstWhere((s) => s.to == e.key);
      rebuilt[e.key] = before[s.from];
    }
  }
  var gained = 0;
  for (final x in m.merged) {
    rebuilt[x.at] = x.value;
    gained += x.value;
  }
  expect(gained, m.gained);
  final sp = m.spawned;
  if (sp != null) {
    expect(rebuilt[sp.at], 0);
    rebuilt[sp.at] = sp.value;
  }
  expect(rebuilt, after);
}
