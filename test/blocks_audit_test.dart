// M2 검정: 블록 내리기 규칙을 계획(M2 계획 확인 결과 B-2·B-3)만 보고 따로 만든
// 기준 엔진과 무작위로 대조하고, 저장 손상 퍼징·가방 공정성·끌기 한계를 본다.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/blocks/blocks_engine.dart';
import 'package:game/src/games/blocks/blocks_input.dart';
import 'package:game/src/games/blocks/blocks_pieces.dart';

import 'support/blocks_fixtures.dart';

// ---------------------------------------------------------------------------
// 기준 엔진(계획 글만 보고 단순하게 다시 짠 것). 조각 회전은 표가 아니라
// 0번 회전 칸에 공식 (x, y) → (N-1-y, x)를 직접 적용해 만든다.
// ---------------------------------------------------------------------------

/// 계획 B-2 표의 0번 회전 칸(코드 표를 쓰지 않는다).
const Map<String, (int, List<(int, int)>)> planPieces = {
  'i3': (3, [(0, 1), (1, 1), (2, 1)]),
  'l3': (2, [(0, 0), (1, 0), (1, 1)]),
  'o': (2, [(0, 0), (1, 0), (0, 1), (1, 1)]),
  't': (3, [(1, 0), (0, 1), (1, 1), (2, 1)]),
  's': (3, [(1, 0), (2, 0), (0, 1), (1, 1)]),
  'l4': (3, [(2, 0), (0, 1), (1, 1), (2, 1)]),
  'plus': (3, [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)]),
  'u': (3, [(0, 0), (2, 0), (0, 1), (1, 1), (2, 1)]),
  'l5': (4, [(3, 0), (0, 1), (1, 1), (2, 1), (3, 1)]),
};

List<(int, int)> refCells(String k, int r) {
  final (n, base) = planPieces[k]!;
  var cells = base;
  for (var i = 0; i < r % 4; i++) {
    cells = [for (final (x, y) in cells) (n - 1 - y, x)];
  }
  return cells;
}

Set<(int, int)> asSet(Iterable<(int, int)> c) => c.toSet();

class RefEngine {
  RefEngine(this.random) {
    kind = take();
    next = [take(), take()];
    spawn(kind);
  }

  RefEngine.from(BlocksEngine e, this.random, List<String> bagLeft) {
    for (var y = 0; y < 16; y++) {
      for (var x = 0; x < 9; x++) {
        grid[y][x] = e.isFilled(x, y);
      }
    }
    kind = e.kind.name;
    rot = e.rotation;
    px = e.x;
    py = e.y;
    lowest = py;
    next = [for (final k in e.next) k.name];
    bag.addAll(bagLeft);
    score = e.score;
    lines = e.lines;
  }

  final Random random;
  final List<List<bool>> grid = List.generate(16, (_) => List.filled(9, false));
  final List<String> bag = [];
  late List<String> next;
  late String kind;
  int rot = 0, px = 0, py = 0;
  int score = 0, lines = 0;
  bool over = false;
  int fallAcc = 0, lockAcc = 0, resets = 0, lowest = 0;

  int get level => min(99, 1 + lines ~/ 10);
  int get interval => max(100, 800 - (level - 1) * 70);

  String take() {
    if (bag.isEmpty) {
      // 같은 Random 흐름을 쓰려고 enum 순서 목록을 섞는다(섞는 방법은 계획 그대로).
      bag.addAll([
        for (final k in List.of(PieceKind.values)..shuffle(random)) k.name,
      ]);
    }
    return bag.removeAt(0);
  }

  bool blocked(int x, int y) =>
      x < 0 || x >= 9 || y < 0 || y >= 16 || grid[y][x];

  bool fits(String k, int r, int x, int y) {
    for (final (cx, cy) in refCells(k, r)) {
      if (blocked(x + cx, y + cy)) return false;
    }
    return true;
  }

  bool get grounded => !fits(kind, rot, px, py + 1);

  void spawn(String k) {
    final (n, base) = planPieces[k]!;
    final minY = base.map((c) => c.$2).reduce(min);
    kind = k;
    rot = 0;
    px = (9 - n) ~/ 2;
    py = -minY;
    lowest = py;
    fallAcc = 0;
    lockAcc = 0;
    resets = 0;
    if (!fits(k, 0, px, py)) over = true;
  }

  void addScore(int v) => score = min(0x7FFFFFFF, score + v);

  void wentDown() {
    if (py > lowest) {
      lowest = py;
      resets = 0;
      lockAcc = 0;
    }
  }

  void resetLock(bool counts) {
    if (counts && resets < 15) {
      lockAcc = 0;
      resets++;
    }
  }

  bool shift(int dx) {
    if (over || !fits(kind, rot, px + dx, py)) return false;
    final g = grounded;
    px += dx;
    resetLock(g);
    return true;
  }

  bool rotate() {
    if (over || kind == 'o' || kind == 'plus') return false;
    final g = grounded;
    final r = (rot + 1) % 4;
    for (final (dx, dy) in const [
      (0, 0),
      (-1, 0),
      (1, 0),
      (-2, 0),
      (2, 0),
      (0, -1),
      (0, 1),
    ]) {
      // 구현이 더한 규칙: 놓임 지연 횟수를 다 쓰면 위로 차기 없음.
      if (dy < 0 && resets >= 15) continue;
      if (fits(kind, r, px + dx, py + dy)) {
        rot = r;
        px += dx;
        py += dy;
        resetLock(g || dy < 0);
        if (dy > 0) wentDown();
        return true;
      }
    }
    return false;
  }

  bool softDrop() {
    if (over || grounded) return false;
    py++;
    fallAcc = 0;
    wentDown();
    addScore(1);
    return true;
  }

  int hardDrop() {
    if (over) return 0;
    var n = 0;
    while (!grounded) {
      py++;
      n++;
    }
    addScore(2 * n);
    lock();
    return n;
  }

  void tick(int dt) {
    if (over) return;
    dt = dt.clamp(0, 250);
    if (!grounded) {
      if (resets < 15) lockAcc = 0;
      fallAcc += dt;
      while (fallAcc >= interval) {
        fallAcc -= interval;
        py++;
        wentDown();
        if (grounded) {
          fallAcc = 0;
          break;
        }
      }
      return;
    }
    lockAcc += dt;
    if (lockAcc >= 400) lock();
  }

  int lastCleared = 0;

  void lock() {
    final lv = level;
    for (final (cx, cy) in refCells(kind, rot)) {
      grid[py + cy][px + cx] = true;
    }
    // 꽉 찬 줄을 새 판에 빼고 위를 빈 줄로 채운다(다른 방식).
    final kept = [
      for (final row in grid)
        if (!row.every((c) => c)) List.of(row),
    ];
    final n = 16 - kept.length;
    final fresh = [for (var i = 0; i < n; i++) List.filled(9, false), ...kept];
    for (var y = 0; y < 16; y++) {
      grid[y] = fresh[y];
    }
    addScore(const [0, 100, 300, 500, 800][n] * lv);
    lines = min(0x7FFFFFFF, lines + n);
    lastCleared = n;
    final k = next[0];
    next = [next[1], take()];
    spawn(k);
  }
}

/// 두 엔진의 보이는 상태가 같은지.
void expectSame(BlocksEngine e, RefEngine r, String where) {
  final b = StringBuffer();
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 9; x++) {
      if (e.isFilled(x, y) != r.grid[y][x]) b.write('칸($x,$y) ');
    }
  }
  if (e.kind.name != r.kind) b.write('kind ');
  if (e.rotation != r.rot) b.write('rot ');
  if (e.x != r.px || e.y != r.py) b.write('pos ');
  if (e.score != r.score) b.write('score ${e.score}/${r.score} ');
  if (e.lines != r.lines) b.write('lines ');
  if (e.level != r.level) b.write('level ');
  if (e.fallIntervalMs != r.interval) b.write('interval ');
  if (e.isOver != r.over) b.write('over ');
  if (e.next.map((k) => k.name).join(',') != r.next.join(',')) b.write('next ');
  if (e.isGrounded != r.grounded) b.write('grounded ');
  if (!e.isOver &&
      !setEquals(e.pieceCells.toSet(), {
        for (final (cx, cy) in refCells(r.kind, r.rot)) (r.px + cx, r.py + cy),
      })) {
    b.write('cells ');
  }
  expect(b.toString(), isEmpty, reason: where);
}

bool setEquals<T>(Set<T> a, Set<T> b) =>
    a.length == b.length && a.containsAll(b);

/// 무작위 행동 하나를 두 엔진에 같이 넣는다.
String step(BlocksEngine e, RefEngine r, Random pick) {
  final a = pick.nextInt(100);
  if (a < 18) {
    expect(e.moveLeft(), r.shift(-1));
    return 'left';
  } else if (a < 36) {
    expect(e.moveRight(), r.shift(1));
    return 'right';
  } else if (a < 54) {
    expect(e.rotate(), r.rotate());
    return 'rotate';
  } else if (a < 62) {
    expect(e.softDrop(), r.softDrop());
    return 'soft';
  } else if (a < 66) {
    expect(e.hardDrop(), r.hardDrop());
    return 'hard';
  } else {
    final dt = const [
      0,
      1,
      16,
      17,
      33,
      99,
      100,
      250,
      400,
      1000,
      -5,
    ][pick.nextInt(11)];
    e.tick(dt);
    r.tick(dt);
    return 'tick$dt';
  }
}

void main() {
  group('검정: 조각 표 ↔ 계획 공식', () {
    for (final k in PieceKind.values) {
      for (var r = 0; r < 4; r++) {
        test('${k.name} 회전 $r = 공식으로 돌린 칸', () {
          expect(asSet(pieceCellsOf(k, r)), asSet(refCells(k.name, r)));
          expect(pieceCellsOf(k, r).length, refCells(k.name, r).length);
          // 상자 N×N 안.
          final n = pieceBox(k);
          for (final (x, y) in pieceCellsOf(k, r)) {
            expect(x >= 0 && x < n && y >= 0 && y < n, isTrue);
          }
        });
      }
      test('${k.name} 나오는 자리 = 계획(가운데, 맨 윗줄 0행)', () {
        final (n, base) = planPieces[k.name]!;
        final (sx, sy) = spawnOf(k);
        expect(sx, (9 - n) ~/ 2);
        expect(sy + base.map((c) => c.$2).reduce(min), 0);
      });
    }

    test('9종 모두 서로 다른 모양(돌려도 겹치지 않음) = 고유 세트', () {
      Set<String> shapes(String k) => {
        for (var r = 0; r < 4; r++) _norm(refCells(k, r)),
      };
      final names = planPieces.keys.toList();
      for (var i = 0; i < names.length; i++) {
        for (var j = i + 1; j < names.length; j++) {
          expect(
            shapes(names[i]).intersection(shapes(names[j])),
            isEmpty,
            reason: '${names[i]}/${names[j]}',
          );
        }
      }
    });

    test('상표 거리: 4칸 조각은 4종(O·T·S·L)뿐, 4칸 일자·Z·J 거울 없음', () {
      final four = [
        for (final e in planPieces.entries)
          if (e.value.$2.length == 4) e.key,
      ];
      expect(four, ['o', 't', 's', 'l4']);
      // 4칸 일자(1×4)가 어떤 조각의 회전에도 없다.
      for (final k in planPieces.keys) {
        for (var r = 0; r < 4; r++) {
          final c = refCells(k, r);
          final xs = c.map((p) => p.$1).toSet();
          final ys = c.map((p) => p.$2).toSet();
          expect(
            c.length == 4 && (xs.length == 1 || ys.length == 1),
            isFalse,
            reason: '$k r$r',
          );
        }
      }
    });
  });

  group('검정: 엔진 ↔ 기준 엔진 무작위 대조', () {
    // 대조하는 동안 어떤 상태를 실제로 지나갔는지 센다(덮임 확인).
    final hits = <String, int>{};
    void hit(String k) => hits[k] = (hits[k] ?? 0) + 1;
    void cover(RefEngine r, String what) {
      final kind = what.startsWith('tick') ? 'tick' : what;
      if (r.over) {
        hit('$kind@over');
        return;
      }
      if (!r.fits(r.kind, r.rot, r.px - 1, r.py)) hit('$kind@leftBlocked');
      if (!r.fits(r.kind, r.rot, r.px + 1, r.py)) hit('$kind@rightBlocked');
      hit(r.grounded ? '$kind@grounded' : '$kind@air');
      if (r.resets >= 15) hit('$kind@resets15');
      if (r.lastCleared > 0) hit('$kind@afterClear');
      if (r.py <= 1) hit('$kind@top');
      hit('kick:${r.rot}');
    }

    /// 끝난 판에서 모든 입력이 아무것도 바꾸지 않는지 두 엔진으로 확인.
    void afterOver(BlocksEngine e, RefEngine r) {
      if (!e.isOver) return;
      final before = jsonEncode(e.toJson());
      final rev = e.revision;
      expect(e.moveLeft(), r.shift(-1));
      cover(r, 'left');
      expect(e.moveRight(), r.shift(1));
      cover(r, 'right');
      expect(e.rotate(), r.rotate());
      cover(r, 'rotate');
      expect(e.softDrop(), r.softDrop());
      cover(r, 'soft');
      expect(e.hardDrop(), r.hardDrop());
      cover(r, 'hard');
      e.tick(250);
      r.tick(250);
      cover(r, 'tick');
      expectSame(e, r, '끝 뒤');
      expect(jsonEncode(e.toJson()), before);
      expect(e.revision, rev);
    }

    for (var seed = 0; seed < 60; seed++) {
      test('seed $seed × 1500수', () {
        final e = BlocksEngine(random: Random(seed));
        final r = RefEngine(Random(seed));
        final pick = Random(seed * 7919 + 1);
        expectSame(e, r, '시작');
        for (var i = 0; i < 1500; i++) {
          final what = step(e, r, pick);
          expectSame(e, r, '$i $what');
          cover(r, what.startsWith('tick') ? 'tick' : what);
          if (e.isOver) break;
        }
        afterOver(e, r);
      });
    }

    // 줄 지우기가 자주 일어나도록 아래 8줄을 '구멍 1~2개'로 채운 판에서 시작.
    for (var seed = 0; seed < 60; seed++) {
      test('seed $seed × 거의 찬 판 1500수', () {
        final g = Random(seed + 500);
        final rows = <int, String>{};
        for (var y = 8; y < 16; y++) {
          final holes = {g.nextInt(9), g.nextInt(9)};
          rows[y] = [for (var x = 0; x < 9; x++) holes.contains(x) ? '0' : '1']
              .join();
        }
        final e = blocksFrom(blocksState(rows: rows), seed: seed);
        final r = RefEngine.from(e, Random(seed), ['t', 's', 'u']);
        final pick = Random(seed * 31 + 7);
        for (var i = 0; i < 1500 && !e.isOver; i++) {
          final what = step(e, r, pick);
          expectSame(e, r, '$i $what');
          cover(r, what.startsWith('tick') ? 'tick' : what);
        }
        afterOver(e, r);
      });
    }

    test('덮임: 동작 6 × 상태(벽·바닥·공중·15번·줄 지운 뒤·맨 위·끝)를 모두 지나갔다', () {
      for (final a in ['left', 'right', 'rotate', 'soft', 'hard', 'tick']) {
        for (final c in [
          'leftBlocked',
          'rightBlocked',
          'grounded',
          'air',
          'afterClear',
          'top',
          'over',
        ]) {
          expect(hits['$a@$c'] ?? 0, greaterThan(0), reason: '$a@$c');
        }
      }
      expect(hits.keys.where((k) => k.endsWith('@resets15')), isNotEmpty);
    });

    test('높은 단계(lines 95~)에서 낙하 간격·점수 배수 대조', () {
      for (var seed = 0; seed < 20; seed++) {
        final e = blocksFrom(blocksState(lines: 95 + seed * 40), seed: seed);
        final r = RefEngine.from(e, Random(seed), ['t', 's', 'u']);
        final pick = Random(seed);
        for (var i = 0; i < 800 && !e.isOver; i++) {
          final what = step(e, r, pick);
          expectSame(e, r, '$i $what');
        }
      }
    });

    test('저장 왕복 후에도 같은 흐름(가방·다음)', () {
      for (var seed = 0; seed < 30; seed++) {
        final e = BlocksEngine(random: Random(seed));
        final pick = Random(seed);
        for (var i = 0; i < 200 && !e.isOver; i++) {
          if (pick.nextBool()) e.hardDrop();
          e.moveLeft();
        }
        if (e.isOver) continue;
        final json = jsonDecode(jsonEncode(e.toJson()));
        final a = BlocksEngine.fromJson(json, random: Random(99))!;
        final bagLeft = [for (final b in (json as Map)['bag'] as List) '$b'];
        final r = RefEngine.from(a, Random(99), bagLeft);
        expectSame(a, r, '복원');
        for (var i = 0; i < 300 && !a.isOver; i++) {
          final what = step(a, r, pick);
          expectSame(a, r, '$i $what');
        }
      }
    });
  });

  group('검정: 줄 지우기 모든 조합(9열 × 4줄 고정, 꽉 찬 줄 0~4개)', () {
    // 바닥 4줄 각각을 '꽉 참 - 구멍 하나' 로 만들고, 세로 i3/l5 조각으로 구멍을 채워
    // 지운 줄 수와 남은 줄 모양을 기준 엔진과 대조한다.
    for (var mask = 0; mask < 16; mask++) {
      for (var hole = 0; hole < 9; hole++) {
        test('mask $mask 구멍 $hole', () {
          // 아래 4줄: mask 비트가 1이면 구멍이 [hole]에 있는 줄, 0이면 다른 자리 구멍.
          final rows = <int, String>{};
          for (var i = 0; i < 4; i++) {
            final h = (mask >> i) & 1 == 1 ? hole : (hole + 1 + i) % 9;
            rows[15 - i] = [for (var x = 0; x < 9; x++) x == h ? '0' : '1']
                .join();
          }
          rows[11] = '100000001';
          final e = blocksFrom(blocksState(rows: rows, kind: 'l5', r: 1));
          final r = RefEngine.from(e, Random(0), ['t', 's', 'u']);
          // l5 r1의 세로 막대는 상자 x+2. 구멍 위로 옮긴다.
          final want = hole - 2;
          var guard = 0;
          while (e.x != want && guard++ < 20) {
            if (e.x < want) {
              expect(e.moveRight(), r.shift(1));
            } else {
              expect(e.moveLeft(), r.shift(-1));
            }
          }
          expect(e.hardDrop(), r.hardDrop());
          expectSame(e, r, 'mask $mask hole $hole');
          expect(e.lastCleared, r.lastCleared);
        });
      }
    }
  });

  group('검정: 가방 공정성', () {
    test('2000 seed × 900개: 9개씩 언제나 순열', () {
      for (var seed = 0; seed < 2000; seed++) {
        final bag = PieceBag(Random(seed));
        for (var w = 0; w < 100; w++) {
          final win = {for (var i = 0; i < 9; i++) bag.take()};
          expect(win.length, 9, reason: 'seed $seed window $w');
        }
      }
    });

    test('같은 종류 사이 간격 ≤ 16(가방 경계 포함), 연속 3번 없음', () {
      for (var seed = 0; seed < 300; seed++) {
        final seq = <PieceKind>[];
        final bag = PieceBag(Random(seed));
        for (var i = 0; i < 900; i++) {
          seq.add(bag.take());
        }
        final last = <PieceKind, int>{};
        for (var i = 0; i < seq.length; i++) {
          final k = seq[i];
          if (last[k] != null) {
            expect(i - last[k]!, lessThanOrEqualTo(17));
          }
          last[k] = i;
          if (i >= 2) {
            expect(seq[i - 1] == k && seq[i - 2] == k, isFalse);
          }
        }
      }
    });

    test('첫 조각 분포가 고르다(9000 seed, 카이제곱 < 30)', () {
      final counts = List.filled(9, 0);
      for (var seed = 0; seed < 9000; seed++) {
        counts[BlocksEngine(random: Random(seed)).kind.index]++;
      }
      var chi = 0.0;
      for (final c in counts) {
        chi += pow(c - 1000, 2) / 1000;
      }
      // 자유도 8, p=0.0002 기준 약 30.
      expect(chi, lessThan(30), reason: '$counts');
    });

    test('복원한 가방: 남은 것부터 꺼낸 뒤 새 순열', () {
      for (var seed = 0; seed < 50; seed++) {
        final bag = PieceBag(Random(seed), [PieceKind.u, PieceKind.l5]);
        expect([bag.take(), bag.take()], [PieceKind.u, PieceKind.l5]);
        expect({for (var i = 0; i < 9; i++) bag.take()}.length, 9);
      }
      // 엔진도: 저장한 가방 순서대로 '다음'에 들어온다.
      final e = blocksFrom(blocksState(bag: ['u', 'l5']));
      e.hardDrop();
      expect(e.next[1], PieceKind.u);
      e.hardDrop();
      expect(e.next[1], PieceKind.l5);
    });
  });

  group('검정: 놓임 지연을 끝없이 끌 수 없다(무작위 끌기 봇)', () {
    for (var seed = 0; seed < 200; seed++) {
      test('seed $seed: 떨어뜨리지 않고 옮기기·돌리기만 해도 조각이 놓인다', () {
        final e = blocksFrom(
          blocksState(
            rows: {
              12: '100000001',
              13: '110000011',
              14: '111000111',
              15: '111101111',
            },
            kind: PieceKind.values[seed % 9].name,
            x: 3,
          ),
          seed: seed,
        );
        final pick = Random(seed);
        final locks = e.lockCount;
        var ms = 0;
        // 16ms 프레임마다 옮기기·돌리기를 마구 한다(사람보다 훨씬 빠름).
        while (e.lockCount == locks && !e.isOver) {
          for (var i = 0; i < 3; i++) {
            switch (pick.nextInt(3)) {
              case 0:
                e.moveLeft();
              case 1:
                e.moveRight();
              default:
                e.rotate();
            }
          }
          e.tick(16);
          ms += 16;
          expect(ms, lessThan(60000), reason: '끝없이 끌림');
        }
        // 이론상 최대: 내려갈 줄(16) × (15번 × 400ms + 떨어짐) 정도. 실제로는 훨씬 짧다.
        expect(ms, lessThan(16 * (16 * 400 + 800)));
      });
    }

    test('위로 차기는 횟수를 다 쓰면 막힌다(오르기 한계)', () {
      // 우물 바닥의 i3 세로를 계속 돌려 위로 오르려 해도 최대 15번.
      final e = blocksFrom(
        blocksState(
          rows: {for (var y = 4; y < 16; y++) y: '111101111'},
          kind: 'i3',
          r: 1,
          x: 3,
          y: 1,
        ),
      );
      final startY = e.y;
      var minY = startY;
      for (var i = 0; i < 200; i++) {
        e.rotate();
        if (e.y < minY) minY = e.y;
      }
      expect(startY - minY, lessThanOrEqualTo(15));
    });
  });

  group('검정: 점수·단계 경계', () {
    for (var lines = 0; lines <= 1000; lines += 7) {
      test('lines $lines → 단계·간격', () {
        final e = blocksFrom(blocksState(lines: lines));
        final lv = min(99, 1 + lines ~/ 10);
        expect(e.level, lv);
        expect(e.fallIntervalMs, max(100, 800 - (lv - 1) * 70));
      });
    }
    test('점수 상한: 2³¹-1 근처에서 넘치지 않는다', () {
      final e = blocksFrom(blocksState(score: 0x7FFFFFFF - 3));
      e.hardDrop();
      expect(e.score, 0x7FFFFFFF);
      e.softDrop();
      expect(e.score, 0x7FFFFFFF);
    });
    test('줄 상한: 단계 99에서 4줄 = 800×99', () {
      final rows = {
        12: '111111100',
        for (var y = 13; y < 16; y++) y: '111111110',
      };
      final e = blocksFrom(
        blocksState(rows: rows, kind: 'l5', r: 3, x: 7, lines: 5000),
      );
      final before = e.score;
      final n = e.hardDrop();
      expect(e.lastCleared, 4);
      expect(e.score - before, 2 * n + 800 * 99);
    });
  });

  group('검정: fromJson 손상 퍼징', () {
    final valid = blocksState(
      rows: {15: '111100111', 14: '010000000'},
      kind: 'l4',
      r: 2,
      x: 2,
      y: 5,
      score: 1240,
      lines: 18,
    );
    final junk = <Object?>[
      null,
      true,
      0,
      -1,
      1.5,
      double.nan,
      '',
      '0',
      'plus',
      [],
      ['l3'],
      {},
      {'k': 'o'},
      1 << 40,
      '1' * 144,
      '0' * 145,
    ];
    final fields = ['grid', 'piece', 'next', 'bag', 'score', 'lines'];
    for (final f in fields) {
      for (final (i, j) in junk.indexed) {
        test('$f = junk[$i] → 던지지 않음, 살리면 규칙 유지', () {
          final s = Map<String, Object?>.of(valid)..[f] = j;
          final e = BlocksEngine.fromJson(s, random: Random(0));
          if (e != null) _checkInvariants(e);
        });
      }
    }
    for (final f in ['k', 'r', 'x', 'y']) {
      for (final (i, j) in junk.indexed) {
        test('piece.$f = junk[$i]', () {
          final p = Map<String, Object?>.of(
            valid['piece']! as Map<String, Object?>,
          )..[f] = j;
          final s = Map<String, Object?>.of(valid)..['piece'] = p;
          final e = BlocksEngine.fromJson(s, random: Random(0));
          if (e != null) _checkInvariants(e);
        });
      }
    }
    test('무작위 퍼징 20000번(글자 뒤집기·필드 지우기·형 바꾸기)', () {
      final pick = Random(4);
      final text = jsonEncode(valid);
      var alive = 0;
      for (var i = 0; i < 20000; i++) {
        final chars = text.split('');
        for (var k = 0; k < 1 + pick.nextInt(3); k++) {
          final at = pick.nextInt(chars.length);
          chars[at] = _alphabet[pick.nextInt(_alphabet.length)];
        }
        Object? json;
        try {
          json = jsonDecode(chars.join());
        } on FormatException {
          continue;
        }
        final e = BlocksEngine.fromJson(json, random: Random(i));
        if (e != null) {
          alive++;
          _checkInvariants(e);
          // 살린 판으로 조금 놀아도 던지지 않는다.
          for (var t = 0; t < 30 && !e.isOver; t++) {
            e.rotate();
            e.moveLeft();
            e.tick(250);
          }
        }
      }
      expect(alive, greaterThan(0));
    });
    test('조각이 판 밖(모든 x·y·r 조합) → null 또는 겹치지 않음', () {
      for (final k in PieceKind.values) {
        for (var r = 0; r < 4; r++) {
          for (var x = -5; x < 14; x++) {
            for (var y = -5; y < 20; y++) {
              final s = blocksState(
                kind: k.name,
                r: r,
                x: x,
                y: y,
                rows: {15: '111100111'},
              );
              final e = BlocksEngine.fromJson(s, random: Random(0));
              final inside = refCells(k.name, r).every(
                (c) =>
                    x + c.$1 >= 0 &&
                    x + c.$1 < 9 &&
                    y + c.$2 >= 0 &&
                    y + c.$2 < 16 &&
                    !(y + c.$2 == 15 && '111100111'[x + c.$1] == '1'),
              );
              expect(e != null, inside, reason: '${k.name} r$r ($x,$y)');
            }
          }
        }
      }
    });
    test('최악 저장 크기 < 1KB', () {
      final e = blocksFrom(
        blocksState(
          rows: {for (var y = 1; y < 16; y++) y: '111111110'},
          kind: 'l5',
          r: 3,
          x: 7,
          y: 0,
          next: ['l5', 'plus'],
          bag: ['i3', 'l3', 'o', 't', 's', 'l4', 'u', 'l5'],
          score: 0x7FFFFFFF,
          lines: 0x7FFFFFFF,
        ),
      );
      expect(jsonEncode(e.toJson()).length, lessThan(1024));
    });
  });

  group('검정: AutoRepeat 기준 대조(무작위 dt)', () {
    for (var seed = 0; seed < 40; seed++) {
      test('seed $seed: 누적 횟수 = 기준 공식(한 번에 최대 5)', () {
        final pick = Random(seed);
        final a = AutoRepeat()..press('L');
        var held = 0;
        var total = 0;
        var refTotal = 0;
        int count(int t) => t < 170 ? 0 : 1 + (t - 170) ~/ 50;
        for (var i = 0; i < 300; i++) {
          final dt = pick.nextInt(120) - 10;
          final n = a.advance(dt);
          expect(n, inInclusiveRange(0, 5));
          total += n;
          if (dt > 0) {
            final want = count(held + dt) - count(held);
            refTotal += min(5, want);
            held += dt;
          }
          expect(total, refTotal);
        }
      });
    }
    test('누르고 있는 중 다른 버튼을 뗐다 눌러도 지금 버튼만 반복', () {
      final a = AutoRepeat()..press('L');
      expect(a.advance(200), 1);
      a.release('R');
      expect(a.current, 'L');
      a.press('R');
      expect(a.current, 'R');
      expect(a.advance(100), 0);
      a.release('L');
      expect(a.current, 'R');
      a.release('R');
      expect(a.advance(1000), 0);
    });
  });

  group('검정: 성능(프레임 예산)', () {
    test('tick + 그리기 읽기 10만 번이 1초 안(프레임당 수 µs)', () {
      final e = BlocksEngine(random: Random(1));
      final sw = Stopwatch()..start();
      var frames = 0;
      while (frames < 100000) {
        if (e.isOver) break;
        e.tick(16);
        var n = 0;
        for (var y = 0; y < 16; y++) {
          for (var x = 0; x < 9; x++) {
            if (e.isFilled(x, y)) n++;
          }
        }
        n += e.pieceCells.length;
        expect(n, greaterThan(0));
        frames++;
      }
      sw.stop();
      expect(sw.elapsedMilliseconds / max(1, frames), lessThan(0.5));
    });
  });
}

const String _alphabet = '0123456789{}[]",:-.eatrulsnkxy';

String _norm(List<(int, int)> c) {
  final mx = c.map((p) => p.$1).reduce(min);
  final my = c.map((p) => p.$2).reduce(min);
  final s = [for (final (x, y) in c) '${x - mx},${y - my}']..sort();
  return s.join(';');
}

void _checkInvariants(BlocksEngine e) {
  for (var y = 0; y < 16; y++) {
    var full = true;
    for (var x = 0; x < 9; x++) {
      if (!e.isFilled(x, y)) full = false;
    }
    expect(full, isFalse, reason: '꽉 찬 줄 $y');
  }
  for (final (x, y) in e.pieceCells) {
    expect(x >= 0 && x < 9 && y >= 0 && y < 16, isTrue);
    expect(e.isFilled(x, y), isFalse);
  }
  expect(e.next.length, 2);
  expect(e.score, inInclusiveRange(0, 0x7FFFFFFF));
  expect(e.lines, inInclusiveRange(0, 0x7FFFFFFF));
  expect(e.level, inInclusiveRange(1, 99));
  final j = e.toJson();
  expect((j['bag']! as List).length, lessThanOrEqualTo(8));
  expect(
    BlocksEngine.fromJson(jsonDecode(jsonEncode(j)), random: Random(0)),
    isNotNull,
  );
}
