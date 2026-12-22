import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/merge/merge_engine.dart';

/// 값 16개로 엔진 만들기(틀리면 테스트 실패).
MergeEngine mergeFrom(
  List<int> grid, {
  int score = 0,
  bool target = false,
  Object? prev,
  int seed = 0,
}) {
  final e = MergeEngine.fromJson({
    'grid': grid,
    'score': score,
    'target': target,
    'prev': ?prev,
  }, random: Random(seed));
  if (e == null) throw StateError('잘못된 테스트 판');
  return e;
}

List<int> valuesOf(MergeEngine e) => [
  for (var i = 0; i < MergeEngine.cells; i++) e.valueAt(i),
];

/// 기준 함수: 한 줄(미는 쪽 끝부터)을 합친 결과와 얻은 점수.
(List<int>, int) refLine(List<int> line) {
  final tiles = line.where((v) => v != 0).toList();
  final out = <int>[];
  var gained = 0;
  var i = 0;
  while (i < tiles.length) {
    if (i + 1 < tiles.length && tiles[i] == tiles[i + 1]) {
      out.add(tiles[i] * 2);
      gained += tiles[i] * 2;
      i += 2;
    } else {
      out.add(tiles[i]);
      i++;
    }
  }
  while (out.length < 4) {
    out.add(0);
  }
  return (out, gained);
}

/// [line]을 방향 [d]로 읽히게 둘째 줄(또는 둘째 열)에 놓은 판.
List<int> gridWithLine(List<int> line, MergeDirection d) {
  final g = List<int>.filled(16, 0);
  final cells = MergeEngine.lines(d)[1];
  for (var j = 0; j < 4; j++) {
    g[cells[j]] = line[j];
  }
  return g;
}

void main() {
  group('한 줄 표준 사례 × 4방향', () {
    final cases = <List<int>, List<int>>{
      [2, 2, 2, 2]: [4, 4, 0, 0],
      [2, 2, 2, 0]: [4, 2, 0, 0],
      [0, 2, 2, 2]: [4, 2, 0, 0],
      [4, 4, 8, 0]: [8, 8, 0, 0],
      [2, 2, 4, 4]: [4, 8, 0, 0],
      [2, 0, 0, 2]: [4, 0, 0, 0],
      [8, 0, 8, 8]: [16, 8, 0, 0],
      [0, 0, 0, 2]: [2, 0, 0, 0],
      [4, 2, 2, 0]: [4, 4, 0, 0],
    };
    for (final d in MergeDirection.values) {
      cases.forEach((input, expected) {
        test('${d.name}: $input → $expected', () {
          final e = mergeFrom(gridWithLine(input, d));
          final move = e.move(d)!;
          final cells = MergeEngine.lines(d)[1];
          for (var j = 0; j < 4; j++) {
            final at = cells[j];
            if (move.spawned?.at == at) {
              expect(expected[j], 0);
            } else {
              expect(e.valueAt(at), expected[j], reason: 'j $j');
            }
          }
          expect(move.gained, refLine(input).$2);
          expect(e.score, refLine(input).$2);
        });
      });
      test('${d.name}: [2,4,2,4]는 움직이지 않는다', () {
        final e = mergeFrom(gridWithLine([2, 4, 2, 4], d));
        expect(e.move(d), isNull);
      });
    }

    test('미는 반대쪽: [2,2,2,0] → 오른쪽 [0,0,2,4], [8,0,8,8] → [0,0,8,16]', () {
      var e = mergeFrom([2, 2, 2, 0, ...List.filled(12, 0)]);
      var m = e.move(MergeDirection.right)!;
      var row = valuesOf(e).sublist(0, 4);
      if (m.spawned!.at < 4) row[m.spawned!.at] = 0;
      expect(row, [0, 0, 2, 4]);
      e = mergeFrom([8, 0, 8, 8, ...List.filled(12, 0)]);
      m = e.move(MergeDirection.right)!;
      row = valuesOf(e).sublist(0, 4);
      if (m.spawned!.at < 4) row[m.spawned!.at] = 0;
      expect(row, [0, 0, 8, 16]);
    });
  });

  group('기준 함수와 무작위 대조', () {
    test('2000판 × 4방향: 판 결과·점수가 기준 함수와 같다', () {
      final r = Random(42);
      for (var n = 0; n < 2000; n++) {
        final grid = [
          for (var i = 0; i < 16; i++)
            r.nextInt(3) == 0 ? 0 : 1 << (1 + r.nextInt(4)),
        ];
        if (!MergeEngine.canMoveGrid(grid) || grid.every((v) => v == 0)) {
          continue;
        }
        for (final d in MergeDirection.values) {
          final e = mergeFrom(grid);
          final expected = List<int>.filled(16, 0);
          var gained = 0;
          for (final line in MergeEngine.lines(d)) {
            final (out, g) = refLine([for (final i in line) grid[i]]);
            gained += g;
            for (var j = 0; j < 4; j++) {
              expected[line[j]] = out[j];
            }
          }
          final moved = !_listEq(expected, grid);
          final m = e.move(d);
          if (!moved) {
            expect(m, isNull);
            continue;
          }
          final got = valuesOf(e);
          got[m!.spawned!.at] = 0;
          expect(got, expected);
          expect(m.gained, gained);
          expect(e.score, gained);
        }
      }
    });
  });

  group('수', () {
    test('한 타일은 한 수에 한 번만 합쳐진다', () {
      final e = mergeFrom([4, 4, 8, 16, ...List.filled(12, 0)]);
      final m = e.move(MergeDirection.left)!;
      expect(m.merged.length, 1);
      expect(m.merged.single.value, 8);
      expect(valuesOf(e).sublist(0, 3), [8, 8, 16]);
    });

    test('점수는 합쳐진 값의 합', () {
      final e = mergeFrom([2, 2, 4, 4, 8, 8, 0, 0, ...List.filled(8, 0)]);
      final m = e.move(MergeDirection.left)!;
      expect(m.gained, 4 + 8 + 16);
      expect(e.score, 28);
    });

    test('움직임 없으면 null, 새 타일 없음, canUndo 그대로', () {
      final e = mergeFrom([2, 4, 0, 0, ...List.filled(12, 0)]);
      e.move(MergeDirection.right);
      final before = valuesOf(e);
      expect(e.canUndo, isTrue);
      // 오른쪽으로 다시 밀어도 같다(새 타일 자리에 따라 움직일 수 있으면 건너뜀).
      final again = e.move(MergeDirection.right);
      if (again == null) {
        expect(valuesOf(e), before);
        expect(e.canUndo, isTrue);
      }
      final f = mergeFrom([2, 4, 2, 4, ...List.filled(12, 0)]);
      expect(f.move(MergeDirection.left), isNull);
      expect(f.canUndo, isFalse);
      expect(valuesOf(f), [2, 4, 2, 4, ...List.filled(12, 0)]);
    });

    test('MergeMove: 모든 옛 타일 id가 slides에 한 번씩, merged·spawned 일관', () {
      final r = Random(5);
      for (var seed = 0; seed < 200; seed++) {
        final e = MergeEngine(random: Random(seed));
        for (var k = 0; k < 30 && !e.isOver; k++) {
          final ids = <int>{
            for (var i = 0; i < 16; i++)
              if (e.tileAt(i) != null) e.tileAt(i)!.id,
          };
          final m = e.move(MergeDirection.values[r.nextInt(4)]);
          if (m == null) continue;
          expect(m.slides.map((s) => s.id).toSet(), ids);
          expect(m.slides.length, ids.length);
          for (final mm in m.merged) {
            expect(e.tileAt(mm.at)!.id, mm.id);
            expect(e.tileAt(mm.at)!.value, mm.value);
            // 합친 자리로 옛 타일 둘이 간다.
            expect(m.slides.where((s) => s.to == mm.at).length, 2);
          }
          final s = m.spawned!;
          expect(e.tileAt(s.at)!.id, s.id);
          expect(s.value, anyOf(2, 4));
        }
      }
    });
  });

  group('새 타일', () {
    test('시작 타일 2개(2 또는 4)', () {
      for (var seed = 0; seed < 100; seed++) {
        final e = MergeEngine(random: Random(seed));
        final tiles = valuesOf(e).where((v) => v != 0).toList();
        expect(tiles.length, 2);
        expect(tiles.every((v) => v == 2 || v == 4), isTrue);
        expect(e.score, 0);
        expect(e.canUndo, isFalse);
      }
    });

    test('같은 seed면 같은 판, 새 타일은 빈칸에만', () {
      final a = MergeEngine(random: Random(9));
      final b = MergeEngine(random: Random(9));
      expect(valuesOf(a), valuesOf(b));
      final m = a.move(MergeDirection.left) ?? a.move(MergeDirection.right)!;
      // 새 타일 자리는 미끄러진 뒤 빈칸이었다.
      expect(m.slides.any((s) => s.to == m.spawned!.at), isFalse);
    });

    test('10000번 중 4의 비율은 10% ± 1.5%', () {
      final r = Random(123);
      var fours = 0;
      const n = 10000;
      for (var k = 0; k < n; k++) {
        final e = mergeFrom([
          2,
          ...List.filled(15, 0),
        ], seed: r.nextInt(1 << 30));
        final m = e.move(MergeDirection.right)!;
        if (m.spawned!.value == 4) fours++;
      }
      expect(fours / n, closeTo(0.10, 0.015));
    });
  });

  group('끝·목표', () {
    test('가득 + 같은 이웃 없음 → 끝, 같은 이웃 하나면 아님', () {
      expect(
        MergeEngine.canMoveGrid([
          2, 4, 2, 4, //
          4, 2, 4, 2,
          2, 4, 2, 4,
          4, 2, 4, 2,
        ]),
        isFalse,
      );
      expect(
        MergeEngine.canMoveGrid([
          2, 4, 2, 4, //
          4, 2, 4, 2,
          2, 4, 2, 4,
          4, 2, 4, 4,
        ]),
        isTrue,
      );
    });

    test('마지막 빈칸에 2가 나와 막히면 isOver, 이후 move null·undo false', () {
      var found = false;
      for (var seed = 0; seed < 40 && !found; seed++) {
        final e = mergeFrom([
          4, 8, 16, 0, //
          32, 64, 128, 256,
          512, 1024, 2048, 4096,
          8192, 16384, 32768, 65536,
        ], seed: seed);
        final m = e.move(MergeDirection.right)!;
        if (m.spawned!.value == 2) {
          found = true;
          expect(m.isOver, isTrue);
          expect(e.isOver, isTrue);
          expect(e.canUndo, isFalse);
          expect(e.undo(), isFalse);
          expect(e.move(MergeDirection.left), isNull);
          expect(e.move(MergeDirection.up), isNull);
        } else {
          expect(m.isOver, isFalse);
        }
      }
      expect(found, isTrue);
    });

    test('목표: 처음 닿을 때 한 번만 reachedTarget, 그 뒤에도 계속 둔다', () {
      final e = mergeFrom([1024, 1024, 0, 0, 2, ...List.filled(11, 0)]);
      final m = e.move(MergeDirection.left)!;
      expect(m.reachedTarget, isTrue);
      expect(e.targetReached, isTrue);
      expect(e.maxTile, 2048);
      expect(e.score, 2048);
      final next =
          e.move(MergeDirection.right) ??
          e.move(MergeDirection.down) ??
          e.move(MergeDirection.up)!;
      expect(next.reachedTarget, isFalse);
      expect(e.targetReached, isTrue);
    });

    test('maxValue를 넘지 않는다(2^17)', () {
      final e = mergeFrom([65536, 65536, 0, 0, ...List.filled(12, 0)]);
      e.move(MergeDirection.left);
      expect(e.maxTile, MergeEngine.maxValue);
    });
  });

  group('되돌리기', () {
    test('판·점수·target을 돌리고, 두 번째는 false', () {
      final e = mergeFrom([1024, 1024, 0, 0, 2, ...List.filled(11, 0)]);
      final before = valuesOf(e);
      e.move(MergeDirection.left);
      expect(e.canUndo, isTrue);
      expect(e.undo(), isTrue);
      expect(valuesOf(e), before);
      expect(e.score, 0);
      expect(e.targetReached, isFalse);
      expect(e.canUndo, isFalse);
      expect(e.undo(), isFalse);
    });

    test('새 판에서는 되돌릴 수 없다', () {
      expect(MergeEngine(random: Random(1)).undo(), isFalse);
    });
  });

  group('직렬화', () {
    test('왕복(prev 포함)', () {
      final e = MergeEngine(random: Random(4));
      for (final d in MergeDirection.values) {
        e.move(d);
      }
      final json = e.toJson();
      expect(json.containsKey('prev'), isTrue);
      final back = MergeEngine.fromJson(
        jsonDecode(jsonEncode(json)),
        random: Random(0),
      )!;
      expect(back.toJson(), json);
      expect(back.canUndo, isTrue);
      expect(back.undo(), isTrue);
      expect(back.score, (json['prev'] as Map)['score']);
    });

    test('크기 < 1KB', () {
      final e = mergeFrom(
        [
          2, 4, 8, 16, //
          32, 64, 128, 256,
          512, 1024, 2048, 4096,
          8192, 16384, 32768, 0,
        ],
        score: 2147483647,
        prev: {
          'grid': [
            2, 4, 8, 16, //
            32, 64, 128, 256,
            512, 1024, 2048, 4096,
            8192, 16384, 32768, 0,
          ],
          'score': 2147483000,
          'target': true,
        },
      );
      expect(jsonEncode(e.toJson()).length, lessThan(1024));
    });

    final base = [2, 0, 4, 2, ...List.filled(12, 0)];
    final cases = <String, Object?>{
      '15개': {'grid': base.sublist(1), 'score': 0},
      '17개': {
        'grid': [...base, 0],
        'score': 0,
      },
      '3이 있는 판': {
        'grid': [3, ...base.sublist(1)],
        'score': 0,
      },
      '1이 있는 판': {
        'grid': [1, ...base.sublist(1)],
        'score': 0,
      },
      '0만 있는 판': {'grid': List.filled(16, 0), 'score': 0},
      '2^18': {
        'grid': [262144, ...base.sublist(1)],
        'score': 0,
      },
      '음수 값': {
        'grid': [-2, ...base.sublist(1)],
        'score': 0,
      },
      '실수 값': {
        'grid': [2.0, ...base.sublist(1)],
        'score': 0,
      },
      '음수 점수': {'grid': base, 'score': -1},
      '너무 큰 점수': {'grid': base, 'score': 2147483648},
      '점수 없음': {'grid': base},
      '움직일 수 없는 판': {
        'grid': [
          2, 4, 2, 4, //
          4, 2, 4, 2,
          2, 4, 2, 4,
          4, 2, 4, 2,
        ],
        'score': 10,
      },
      '배열 state': [1, 2],
      'null': null,
      'grid가 글자': {'grid': '2,0,4', 'score': 0},
    };
    cases.forEach((name, state) {
      test('손상 → null: $name', () {
        expect(MergeEngine.fromJson(state, random: Random(0)), isNull);
      });
    });

    test('prev만 깨지면 판은 살고 되돌리기 없음', () {
      for (final prev in [
        {'grid': base.sublist(2), 'score': 0},
        {'grid': base, 'score': -5},
        'oops',
        42,
      ]) {
        final e = MergeEngine.fromJson({
          'grid': base,
          'score': 8,
          'prev': prev,
        }, random: Random(0));
        expect(e, isNotNull);
        expect(e!.canUndo, isFalse);
        expect(e.score, 8);
      }
    });

    test('target 바로잡기: 이상값 false, 2048 이상 타일이 있으면 true', () {
      expect(
        MergeEngine.fromJson({
          'grid': base,
          'score': 0,
          'target': 'yes',
        }, random: Random(0))!.targetReached,
        isFalse,
      );
      expect(
        MergeEngine.fromJson({
          'grid': [2048, ...base.sublist(1)],
          'score': 0,
          'target': false,
        }, random: Random(0))!.targetReached,
        isTrue,
      );
    });
  });
}

bool _listEq(List<int> a, List<int> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
