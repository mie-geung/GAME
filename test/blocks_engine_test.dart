import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/blocks/blocks_engine.dart';
import 'package:game/src/games/blocks/blocks_pieces.dart';

import 'support/blocks_fixtures.dart';

void main() {
  group('이동', () {
    test('왼쪽·오른쪽 벽에서 멈춘다', () {
      final e = blocksFrom(blocksState());
      expect(e.x, 3);
      var n = 0;
      while (e.moveLeft()) {
        n++;
      }
      expect(n, 3);
      expect(e.x, 0);
      while (e.moveRight()) {}
      expect(e.x, 6);
      expect(e.pieceCells.map((c) => c.$1).reduce(max), 8);
    });

    test('쌓인 칸에 막힌다', () {
      final e = blocksFrom(blocksState(rows: {1: '100000000'}, x: 2));
      // plus 왼쪽 칸 (x, 1)이 0열 쌓인 칸에 닿는다.
      expect(e.moveLeft(), isTrue);
      expect(e.x, 1);
      expect(e.moveLeft(), isFalse);
      expect(e.x, 1);
    });

    test('soft drop은 한 칸 + 점수 1, 바닥이면 false(놓지 않음)', () {
      final e = blocksFrom(blocksState());
      expect(e.softDrop(), isTrue);
      expect(e.y, 1);
      expect(e.score, 1);
      while (e.softDrop()) {}
      expect(e.y, 13);
      expect(e.score, 13);
      expect(e.lockCount, 0);
      expect(e.isGrounded, isTrue);
    });

    test('hard drop은 바닥까지 + 칸당 2점, 바로 놓인다', () {
      final e = blocksFrom(blocksState());
      expect(e.hardDrop(), 13);
      expect(e.score, 26);
      expect(e.lockCount, 1);
      expect(blocksRow(e, 15), '000010000');
      expect(blocksRow(e, 14), '000111000');
      expect(blocksRow(e, 13), '000010000');
      expect(e.kind, PieceKind.l3);
      expect(e.next, [PieceKind.o, PieceKind.t]);
    });
  });

  group('회전·벽 차기', () {
    test('o·plus는 돌리지 않는다(false)', () {
      expect(blocksFrom(blocksState()).rotate(), isFalse);
      final o = blocksFrom(blocksState(kind: 'o'));
      expect(o.rotate(), isFalse);
      expect(o.rotation, 0);
    });

    test('빈 곳에서는 제자리 회전', () {
      final e = blocksFrom(blocksState(kind: 't', x: 3, y: 3));
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (1, 3, 3));
      for (var i = 0; i < 3; i++) {
        e.rotate();
      }
      expect(e.rotation, 0);
    });

    test('왼쪽 벽에 붙은 세로 i3 → 가로는 오른쪽 1 차기', () {
      final e = blocksFrom(blocksState(kind: 'i3', r: 1, x: -1, y: 3));
      expect(e.pieceCells.map((c) => c.$1).toSet(), {0});
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (2, 0, 3));
    });

    test('오른쪽 벽에 붙은 세로 i3 → 왼쪽 1 차기', () {
      final e = blocksFrom(blocksState(kind: 'i3', r: 1, x: 7, y: 3));
      expect(e.pieceCells.map((c) => c.$1).toSet(), {8});
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (2, 6, 3));
    });

    test('l5는 벽에서 오른쪽 2 차기가 필요하다', () {
      final e = blocksFrom(blocksState(kind: 'l5', r: 1, x: -2, y: 0));
      expect(e.pieceCells.map((c) => c.$1).toSet(), {0, 1});
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (2, 0, 0));
    });

    test('왼쪽 2 차기', () {
      // l5 r=3: 열 x, x+1. 오른쪽 벽에 붙이면 r=0(열 x..x+3)은 왼쪽 2가 필요.
      final e = blocksFrom(blocksState(kind: 'l5', r: 3, x: 7, y: 3));
      expect(e.pieceCells.map((c) => c.$1).toSet(), {7, 8});
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (0, 5, 3));
    });

    test('바닥에 누운 i3 → 세로는 위로 1 차기', () {
      final e = blocksFrom(blocksState(kind: 'i3', r: 0, x: 3, y: 14));
      expect(e.isGrounded, isTrue);
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (1, 3, 13));
    });

    test('모두 막히면 false, 그대로', () {
      final e = blocksFrom(
        blocksState(kind: 'i3', r: 0, x: 3, y: 14, rows: {14: '111111110'}),
      );
      expect(e.rotate(), isFalse);
      expect((e.rotation, e.x, e.y), (0, 3, 14));
    });

    test('놓임 지연 15번을 다 쓰면 위로 차기는 막힌다(무한히 오르기 방지)', () {
      final e = blocksFrom(blocksState(kind: 'i3', r: 0, x: 3, y: 14));
      for (var i = 0; i < 15; i++) {
        i.isEven ? e.moveLeft() : e.moveRight();
      }
      expect(e.rotate(), isFalse);
      expect(e.y, 14);
    });

    test('나온 자리에서 바로 돌린다: 빈 판에서 모든 조각', () {
      for (final k in PieceKind.values) {
        if (isSymmetric(k)) continue;
        final (sx, sy) = spawnOf(k);
        final e = blocksFrom(blocksState(kind: k.name, x: sx, y: sy));
        // 네 번 연달아 돌려도 매번 돌아가고, 칸은 언제나 판 안이다.
        for (var i = 1; i <= 4; i++) {
          expect(e.rotate(), isTrue, reason: '${k.name} $i번째');
          expect(e.rotation, i & 3, reason: k.name);
          for (final (cx, cy) in e.pieceCells) {
            expect(cx >= 0 && cx < 9 && cy >= 0 && cy < 16, isTrue);
          }
        }
        expect(e.score, 0, reason: '아래 차기는 점수를 주지 않는다');
      }
    });

    test('나온 i3는 아래로 1 차기로 선다(판 위로 나가지 않음)', () {
      final (sx, sy) = spawnOf(PieceKind.i3);
      expect((sx, sy), (3, -1));
      final e = blocksFrom(blocksState(kind: 'i3', x: sx, y: sy));
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (1, 3, 0));
      expect(e.pieceCells.toSet(), {(4, 0), (4, 1), (4, 2)});
      // 다시 돌리면 제자리(가로는 1행), 더 내려가지 않는다.
      expect(e.rotate(), isTrue);
      expect((e.rotation, e.x, e.y), (2, 3, 0));
    });

    test('나온 줄에서 벽에 붙여도 돌린다(왼쪽·오른쪽 벽)', () {
      for (final k in PieceKind.values) {
        if (isSymmetric(k)) continue;
        final (sx, sy) = spawnOf(k);
        for (final toLeft in [true, false]) {
          final e = blocksFrom(blocksState(kind: k.name, x: sx, y: sy));
          while (toLeft ? e.moveLeft() : e.moveRight()) {}
          expect(e.y, sy);
          expect(e.rotate(), isTrue, reason: '${k.name} 왼쪽=$toLeft');
          for (final (cx, cy) in e.pieceCells) {
            expect(cx >= 0 && cx < 9 && cy >= 0 && cy < 16, isTrue);
          }
        }
      }
      // i3: 왼쪽 벽(x=0) → (0,0)·옆 차기·위 차기는 판 위로 나가 막히고 아래로 1.
      final l = blocksFrom(blocksState(kind: 'i3', x: 0, y: -1));
      expect(l.rotate(), isTrue);
      expect((l.rotation, l.x, l.y), (1, 0, 0));
      final r = blocksFrom(blocksState(kind: 'i3', x: 6, y: -1));
      expect(r.rotate(), isTrue);
      expect((r.rotation, r.x, r.y), (1, 6, 0));
    });

    test('아래로 차기는 쌓인 칸으로 밀고 들어가지 않는다', () {
      // 세운 i3가 들어갈 (4, 2)가 막혀 있으면 돌리지 않고 그대로.
      final e = blocksFrom(
        blocksState(kind: 'i3', x: 3, y: -1, rows: {2: '000010000'}),
      );
      expect(e.rotate(), isFalse);
      expect((e.rotation, e.x, e.y), (0, 3, -1));
      // 옆 칸이 막혀도 같은 결과(어느 차기도 쌓인 칸과 겹치지 않음).
      for (var c = 0; c < 9; c++) {
        final rows = {2: List.generate(9, (i) => i == c ? '1' : '0').join()};
        final f = blocksFrom(blocksState(kind: 'i3', x: 3, y: -1, rows: rows));
        final ok = f.rotate();
        expect(ok, c != 4, reason: '열 $c');
        final filled = {
          for (var y = 0; y < 16; y++)
            for (var x = 0; x < 9; x++)
              if (f.isFilled(x, y)) (x, y),
        };
        expect(f.pieceCells.toSet().intersection(filled), isEmpty);
      }
    });

    test('아래로 차기로 시간을 끌 수 없다(돌리기만 해도 결국 놓인다)', () {
      final e = blocksFrom(blocksState(kind: 'i3', x: 3, y: -1));
      var steps = 0;
      while (e.lockCount == 0 && steps < 10000) {
        e.rotate();
        e.tick(30);
        steps++;
      }
      expect(e.lockCount, 1);
    });

    test('위로 차기를 되풀이해도 계속 오르지 않는다', () {
      final e = blocksFrom(blocksState(kind: 'i3', r: 0, x: 3, y: 14));
      var minY = e.y;
      for (var i = 0; i < 200; i++) {
        e.rotate();
        e.tick(30);
        if (e.lockCount > 0) break;
        minY = min(minY, e.y);
      }
      expect(e.lockCount, 1);
      expect(minY, greaterThanOrEqualTo(12));
    });
  });

  group('중력', () {
    test('단계 1: 799ms 그대로, 800ms에 한 칸', () {
      final e = BlocksEngine(random: Random(1));
      final y0 = e.y;
      expect(e.fallIntervalMs, 800);
      e.tick(250);
      e.tick(250);
      e.tick(250);
      e.tick(49);
      expect(e.y, y0);
      e.tick(1);
      expect(e.y, y0 + 1);
    });

    test('단계별 간격: max(100, 800 - (L-1)×70)', () {
      int interval(int lines) =>
          blocksFrom(blocksState(lines: lines)).fallIntervalMs;
      expect(interval(0), 800);
      expect(interval(10), 730);
      expect(interval(90), 170);
      expect(interval(100), 100);
      expect(interval(5000), 100);
    });

    test('단계 11 이상은 100ms마다 한 칸', () {
      final e = blocksFrom(blocksState(lines: 100));
      expect(e.level, 11);
      e.tick(99);
      expect(e.y, 0);
      e.tick(1);
      expect(e.y, 1);
      e.tick(200);
      expect(e.y, 3);
    });

    test('긴 dt는 250으로 자른다', () {
      final e = blocksFrom(blocksState(lines: 100));
      e.tick(100000);
      expect(e.y, 2);
      e.tick(-50);
      expect(e.y, 2);
    });

    test('revision은 그림이 바뀔 때만 커진다', () {
      final e = blocksFrom(blocksState());
      final r0 = e.revision;
      final s0 = e.statsRevision;
      e.tick(100);
      expect(e.revision, r0);
      e.tick(250);
      e.tick(250);
      e.tick(250);
      expect(e.revision, greaterThan(r0));
      expect(e.statsRevision, s0);
      e.moveLeft();
      expect(e.statsRevision, s0);
      e.softDrop();
      expect(e.statsRevision, greaterThan(s0));
    });
  });

  group('놓임 지연', () {
    BlocksEngine grounded() {
      final e = blocksFrom(blocksState());
      while (e.softDrop()) {}
      return e;
    }

    test('바닥에 닿고 400ms 뒤 놓인다', () {
      final e = grounded();
      e.tick(250);
      e.tick(149);
      expect(e.lockCount, 0);
      e.tick(1);
      expect(e.lockCount, 1);
    });

    test('움직이면 다시 400ms', () {
      final e = grounded();
      run(e, 300);
      expect(e.moveLeft(), isTrue);
      run(e, 300);
      expect(e.lockCount, 0);
      expect(e.rotate(), isFalse); // plus는 돌지 않는다 → 초기화 없음
      e.tick(100);
      expect(e.lockCount, 1);
    });

    test('15번 뒤에는 초기화되지 않는다', () {
      final e = grounded();
      for (var i = 0; i < 15; i++) {
        run(e, 300);
        expect(i.isEven ? e.moveLeft() : e.moveRight(), isTrue);
        expect(e.lockCount, 0, reason: '$i');
      }
      run(e, 300);
      expect(e.moveLeft(), isTrue);
      e.tick(100);
      expect(e.lockCount, 1);
    });

    test('더 낮은 줄에 닿으면 횟수가 초기화된다', () {
      // o(2칸 폭)가 13·14행, 5칸짜리 턱(15행 0~4열) 위에 있다.
      final e = blocksFrom(
        blocksState(kind: 'o', x: 3, y: 13, rows: {15: '111110000'}),
      );
      expect(e.isGrounded, isTrue);
      for (var i = 0; i < 15; i++) {
        i.isEven ? e.moveLeft() : e.moveRight();
      }
      expect(e.x, 2);
      // 횟수를 다 썼다: 턱 위에서 옮겨도 초기화되지 않는다.
      run(e, 300);
      expect(e.moveRight(), isTrue); // x 3
      expect(e.moveRight(), isTrue); // x 4 (아직 턱 위)
      expect(e.isGrounded, isTrue);
      expect(e.moveRight(), isTrue); // x 5: 턱 밖 → 떨어진다
      expect(e.isGrounded, isFalse);
      e.tick(250);
      e.tick(250);
      e.tick(250);
      e.tick(50);
      expect(e.y, 14);
      expect(e.isGrounded, isTrue);
      expect(e.lockCount, 0);
      // 더 낮은 줄: 다시 15번 쓸 수 있다.
      run(e, 300);
      expect(e.moveRight(), isTrue);
      run(e, 300);
      expect(e.lockCount, 0);
      e.tick(100);
      expect(e.lockCount, 1);
    });

    test('바닥에서 벗어나면 다시 떨어진다', () {
      final e = blocksFrom(
        blocksState(kind: 'o', x: 0, y: 13, rows: {15: '110000000'}),
      );
      expect(e.isGrounded, isTrue);
      run(e, 300);
      e.moveRight();
      e.moveRight();
      expect(e.isGrounded, isFalse);
      e.tick(250);
      e.tick(250);
      e.tick(250);
      e.tick(50);
      expect(e.y, 14);
      run(e, 399);
      expect(e.lockCount, 0);
      e.tick(1);
      expect(e.lockCount, 1);
    });
  });

  group('줄 지우기·점수', () {
    test('한 줄 지움: 위 줄이 내려오고 100 × 단계', () {
      final e = blocksFrom(
        blocksState(
          kind: 'i3',
          r: 1,
          x: 7,
          y: 0,
          rows: {12: '100000000', 15: '111111110'},
        ),
      );
      final dropped = e.hardDrop();
      expect(dropped, 13);
      expect(e.lastCleared, 1);
      expect(e.lines, 1);
      expect(e.score, 26 + 100);
      expect(blocksRow(e, 15), '000000001');
      expect(blocksRow(e, 14), '000000001');
      expect(blocksRow(e, 13), '100000000');
      expect(blocksRow(e, 12), '000000000');
    });

    test('떨어진 두 줄(사이 빈 줄 포함): 300', () {
      final e = blocksFrom(
        blocksState(
          kind: 'i3',
          r: 1,
          x: 7,
          y: 0,
          rows: {
            12: '000001000',
            13: '111111110',
            14: '111100000',
            15: '111111110',
          },
        ),
      );
      e.hardDrop();
      expect(e.lastCleared, 2);
      expect(e.score, 2 * 13 + 300);
      expect(blocksRow(e, 15), '111100001');
      expect(blocksRow(e, 14), '000001000');
      expect(blocksRow(e, 13), '000000000');
    });

    test('세 줄: 500', () {
      final e = blocksFrom(
        blocksState(
          kind: 'i3',
          r: 1,
          x: 7,
          y: 0,
          rows: {13: '111111110', 14: '111111110', 15: '111111110'},
        ),
      );
      e.hardDrop();
      expect(e.lastCleared, 3);
      expect(e.score, 26 + 500);
      for (var y = 0; y < 16; y++) {
        expect(blocksRow(e, y), '000000000');
      }
    });

    test('네 줄: 800, 위 칸이 4줄 내려온다', () {
      final e = blocksFrom(
        blocksState(
          kind: 'l5',
          r: 3,
          x: 7,
          y: 0,
          rows: {
            11: '100000000',
            12: '111111100',
            13: '111111110',
            14: '111111110',
            15: '111111110',
          },
        ),
      );
      e.hardDrop();
      expect(e.lastCleared, 4);
      expect(e.lines, 4);
      expect(e.score, 2 * 12 + 800);
      expect(blocksRow(e, 15), '100000000');
      expect(blocksRow(e, 14), '000000000');
    });

    test('점수는 놓기 전 단계로 곱한다', () {
      final e = blocksFrom(
        blocksState(
          kind: 'i3',
          r: 1,
          x: 7,
          y: 13,
          rows: {15: '111111110'},
          lines: 9,
        ),
      );
      expect(e.level, 1);
      e.hardDrop();
      expect(e.score, 100);
      expect(e.lines, 10);
      expect(e.level, 2);

      final f = blocksFrom(
        blocksState(
          kind: 'i3',
          r: 1,
          x: 7,
          y: 13,
          rows: {15: '111111110'},
          lines: 25,
        ),
      );
      expect(f.level, 3);
      f.hardDrop();
      expect(f.score, 300);
    });

    test('10줄마다 단계 +1, 최대 99', () {
      expect(blocksFrom(blocksState(lines: 0)).level, 1);
      expect(blocksFrom(blocksState(lines: 19)).level, 2);
      expect(blocksFrom(blocksState(lines: 980)).level, 99);
      expect(blocksFrom(blocksState(lines: 50000)).level, 99);
    });

    test('점수 상한 2³¹-1', () {
      final e = blocksFrom(blocksState(score: maxBlocksValue - 3));
      e.hardDrop();
      expect(e.score, maxBlocksValue);
      final f = blocksFrom(blocksState(score: maxBlocksValue));
      f.softDrop();
      expect(f.score, maxBlocksValue);
    });
  });

  group('가방', () {
    test('처음 9개(지금 + 다음…)는 9종 한 번씩, 같은 seed 같은 순서', () {
      List<PieceKind> firstNine(int seed) {
        final e = BlocksEngine(random: Random(seed));
        final seen = [e.kind, ...e.next];
        // 판을 비워 두려고 매번 새 엔진으로 상태를 옮긴다.
        var state = e.toJson();
        while (seen.length < 9) {
          final s = Map<String, Object?>.of(state);
          s['grid'] = blocksGrid();
          final step = BlocksEngine.fromJson(s, random: Random(seed))!;
          step.hardDrop();
          seen.add(step.next.last);
          state = step.toJson();
        }
        return seen;
      }

      for (final seed in [0, 7, 99]) {
        final a = firstNine(seed);
        expect(a.toSet().length, 9, reason: '$seed');
        expect(firstNine(seed), a);
      }
    });

    test('다른 seed는 (대개) 다른 순서', () {
      final a = BlocksEngine(random: Random(1));
      final b = BlocksEngine(random: Random(2));
      final c = BlocksEngine(random: Random(3));
      final orders = {
        for (final e in [a, b, c]) [e.kind, ...e.next].join(','),
      };
      expect(orders.length, greaterThan(1));
    });
  });

  group('끝', () {
    BlocksEngine over() {
      // 다음 조각 o는 3·4열 0·1행에 나온다. 1행 3열이 막혀 있다.
      final e = blocksFrom(
        blocksState(
          kind: 'i3',
          r: 1,
          x: 7,
          next: ['o', 't'],
          rows: {1: '000100000'},
        ),
      );
      e.hardDrop();
      return e;
    }

    test('나올 자리가 막히면 끝', () {
      final e = over();
      expect(e.isOver, isTrue);
      expect(e.kind, PieceKind.o);
    });

    test('끝난 판에서는 입력·tick이 아무것도 바꾸지 않는다', () {
      final e = over();
      final before = jsonEncode(e.toJson());
      final rev = e.revision;
      expect(e.moveLeft(), isFalse);
      expect(e.moveRight(), isFalse);
      expect(e.rotate(), isFalse);
      expect(e.softDrop(), isFalse);
      expect(e.hardDrop(), 0);
      e.tick(250);
      e.tick(250);
      expect(jsonEncode(e.toJson()), before);
      expect(e.revision, rev);
      expect(e.lockCount, 1);
    });

    test('새 판은 끝나지 않았다', () {
      for (var seed = 0; seed < 20; seed++) {
        expect(BlocksEngine(random: Random(seed)).isOver, isFalse);
      }
    });

    test('계속 떨어뜨리면 언젠가 끝난다(무한 루프 없음)', () {
      final e = BlocksEngine(random: Random(5));
      var n = 0;
      while (!e.isOver && n < 500) {
        e.hardDrop();
        n++;
      }
      expect(e.isOver, isTrue);
    });
  });

  group('저장', () {
    test('왕복: 판·조각·다음·가방·점수·줄', () {
      final e = blocksFrom(
        blocksState(
          kind: 'l4',
          r: 2,
          x: 2,
          y: 5,
          rows: {14: '101010101', 15: '111101111'},
          next: ['u', 'l5'],
          bag: ['t', 's'],
          score: 1240,
          lines: 18,
        ),
      );
      final json = e.toJson();
      expect(json['piece'], {'k': 'l4', 'r': 2, 'x': 2, 'y': 5});
      expect(json['next'], ['u', 'l5']);
      expect(json['bag'], ['t', 's']);
      expect(json['score'], 1240);
      expect(json['lines'], 18);
      expect(e.level, 2);
      final back = BlocksEngine.fromJson(
        jsonDecode(jsonEncode(json)),
        random: Random(0),
      )!;
      expect(back.toJson(), json);
      expect(blocksRow(back, 15), '111101111');
    });

    test('새 엔진도 왕복한다', () {
      final e = BlocksEngine(random: Random(3));
      e.hardDrop();
      final json = e.toJson();
      expect(BlocksEngine.fromJson(json, random: Random(0))!.toJson(), json);
      expect((json['bag']! as List).length, inInclusiveRange(0, 8));
    });

    test('손상 사례는 모두 null', () {
      Map<String, Object?> s() => blocksState();
      final grid = blocksGrid();
      final cases = <String, Object?>{
        '배열': <Object?>[],
        '문자열': 'x',
        'null': null,
        'grid 143': {...s(), 'grid': grid.substring(1)},
        'grid 145': {...s(), 'grid': '${grid}0'},
        'grid 글자 2': {...s(), 'grid': '2${grid.substring(1)}'},
        'grid 숫자': {...s(), 'grid': 0},
        '꽉 찬 줄': blocksState(rows: {15: '111111111'}),
        '모르는 kind': blocksState(kind: 'i4'),
        'kind 숫자': {
          ...s(),
          'piece': {'k': 1, 'r': 0, 'x': 3, 'y': 0},
        },
        'r 4': blocksState(r: 4),
        'r -1': blocksState(r: -1),
        'x 실수': {
          ...s(),
          'piece': {'k': 'plus', 'r': 0, 'x': 3.0, 'y': 0},
        },
        'piece 없음': {...s()}..remove('piece'),
        '쌓인 칸과 겹침': blocksState(rows: {1: '000010000'}),
        '판 밖 왼쪽': blocksState(x: -1),
        '판 밖 위': blocksState(y: -1),
        '판 밖 아래': blocksState(y: 14),
        'next 1개': blocksState(next: ['o']),
        'next 3개': blocksState(next: ['o', 't', 's']),
        'next 모름': blocksState(next: ['o', 'zz']),
        'bag 중복': blocksState(bag: ['t', 't']),
        'bag 9개': blocksState(bag: [for (final k in PieceKind.values) k.name]),
        'bag 모름': blocksState(bag: ['q']),
        'bag 문자열': {...s(), 'bag': 't'},
        '점수 음수': blocksState(score: -1),
        '점수 실수': {...s(), 'score': 1.5},
        '점수 너무 큼': {...s(), 'score': maxBlocksValue + 1},
        '줄 음수': blocksState(lines: -1),
        '줄 문자열': {...s(), 'lines': '3'},
      };
      for (final MapEntry(:key, :value) in cases.entries) {
        expect(
          BlocksEngine.fromJson(value, random: Random(0)),
          isNull,
          reason: key,
        );
      }
    });

    test('bag 0개·8개는 괜찮다', () {
      expect(
        BlocksEngine.fromJson(blocksState(bag: []), random: Random(0)),
        isNotNull,
      );
      final eight = [for (final k in PieceKind.values.skip(1)) k.name];
      expect(
        BlocksEngine.fromJson(blocksState(bag: eight), random: Random(0)),
        isNotNull,
      );
    });

    test('최악 크기 < 1KB', () {
      final e = blocksFrom(
        blocksState(
          rows: {for (var y = 4; y < 16; y++) y: '111111110'},
          kind: 'l5',
          r: 1,
          x: 0,
          y: 0,
          bag: [for (final k in PieceKind.values.skip(1)) k.name],
          next: ['plus', 'plus'],
          score: maxBlocksValue,
          lines: maxBlocksValue,
        ),
      );
      expect(utf8.encode(jsonEncode(e.toJson())).length, lessThan(1024));
    });
  });
}
