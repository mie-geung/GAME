// M3 검정: 지뢰 찾기 엔진을 계획 글만 보고 따로 짠 기준 엔진과 무작위로 대조한다.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/mines/mines_engine.dart';

import 'support/mines_fixtures.dart';

/// 기준 엔진(계획 B-2 글 그대로, 다른 방식: 2차원 좌표 + 스택 DFS).
class RefMines {
  RefMines(this.rows, this.cols, this.count)
    : mine = List.generate(rows, (_) => List.filled(cols, false)),
      st = List.generate(rows, (_) => List.filled(cols, 'c')),
      boom = List.generate(rows, (_) => List.filled(cols, false));

  final int rows, cols, count;
  final List<List<bool>> mine;
  final List<List<String>> st; // c / o / f
  final List<List<bool>> boom;
  bool started = false;
  String status = 'playing';

  Iterable<(int, int)> around(int r, int c) sync* {
    for (final dr in const [-1, 0, 1]) {
      for (final dc in const [-1, 0, 1]) {
        if (dr == 0 && dc == 0) continue;
        final rr = r + dr, cc = c + dc;
        if (rr < 0 || cc < 0 || rr >= rows || cc >= cols) continue;
        yield (rr, cc);
      }
    }
  }

  int num(int r, int c) => around(r, c).where((p) => mine[p.$1][p.$2]).length;

  void place(int r0, int c0, Random rnd) {
    final pool = <(int, int)>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if ((r - r0).abs() <= 1 && (c - c0).abs() <= 1) continue;
        pool.add((r, c));
      }
    }
    for (var k = 0; k < count; k++) {
      final j = k + rnd.nextInt(pool.length - k);
      final t = pool[k];
      pool[k] = pool[j];
      pool[j] = t;
      mine[pool[k].$1][pool[k].$2] = true;
    }
    started = true;
  }

  void flood(int r, int c) {
    final stack = [(r, c)];
    while (stack.isNotEmpty) {
      final (a, b) = stack.removeLast();
      if (st[a][b] != 'c' || mine[a][b]) continue;
      st[a][b] = 'o';
      if (num(a, b) == 0) stack.addAll(around(a, b));
    }
  }

  int get opened => [
    for (final row in st)
      for (final s in row)
        if (s == 'o') 1,
  ].length;

  void winCheck() {
    if (status != 'playing') return;
    var safeOpen = 0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (st[r][c] == 'o' && !mine[r][c]) safeOpen++;
      }
    }
    if (safeOpen == rows * cols - count) {
      status = 'won';
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          if (mine[r][c]) st[r][c] = 'f';
        }
      }
    }
  }

  bool open(int r, int c, Random rnd) {
    if (status != 'playing' || st[r][c] != 'c') return false;
    if (!started) place(r, c, rnd);
    if (mine[r][c]) {
      st[r][c] = 'o';
      boom[r][c] = true;
      status = 'lost';
      return true;
    }
    flood(r, c);
    winCheck();
    return true;
  }

  bool flag(int r, int c) {
    if (status != 'playing') return false;
    if (st[r][c] == 'c') {
      st[r][c] = 'f';
      return true;
    }
    if (st[r][c] == 'f') {
      st[r][c] = 'c';
      return true;
    }
    return false;
  }

  bool chord(int r, int c) {
    if (status != 'playing' || st[r][c] != 'o') return false;
    final n = num(r, c);
    if (n == 0) return false;
    final ar = around(r, c).toList();
    if (ar.where((p) => st[p.$1][p.$2] == 'f').length != n) return false;
    final closed = ar.where((p) => st[p.$1][p.$2] == 'c').toList();
    if (closed.isEmpty) return false;
    var hit = false;
    for (final (a, b) in closed) {
      if (mine[a][b]) {
        st[a][b] = 'o';
        boom[a][b] = true;
        hit = true;
      }
    }
    for (final (a, b) in closed) {
      if (!mine[a][b]) flood(a, b);
    }
    if (hit) {
      status = 'lost';
    } else {
      winCheck();
    }
    return true;
  }
}

/// 두 엔진의 모든 보이는 상태를 비교한다.
void expectSame(MinesEngine e, RefMines r, String where) {
  final flags = [
    for (final row in r.st)
      for (final s in row)
        if (s == 'f') 1,
  ].length;
  expect(e.status.name, r.status, reason: '$where status');
  expect(e.started, r.started, reason: '$where started');
  expect(e.flagCount, flags, reason: '$where flagCount');
  expect(e.minesLeft, r.count - flags, reason: '$where minesLeft');
  var openSafe = 0;
  for (var row = 0; row < r.rows; row++) {
    for (var col = 0; col < r.cols; col++) {
      final i = row * r.cols + col;
      final s = r.st[row][col];
      if (s == 'o' && !r.mine[row][col]) openSafe++;
      expect(e.isOpen(i), s == 'o', reason: '$where open $i');
      expect(e.isFlagged(i), s == 'f', reason: '$where flag $i');
      expect(e.isMine(i), r.started && r.mine[row][col], reason: '$where mine');
      expect(e.isExploded(i), r.boom[row][col], reason: '$where boom $i');
      expect(
        e.isWrongFlag(i),
        r.status == 'lost' && s == 'f' && !r.mine[row][col],
        reason: '$where wrong flag $i',
      );
      if (r.started) {
        expect(e.adjacent(i), r.num(row, col), reason: '$where adj $i');
      }
    }
  }
  expect(e.openedSafe, openSafe, reason: '$where openedSafe');
}

/// 무작위 대조에서 실제로 지나간 경우를 센다.
final Map<String, int> coverage = {};
void hit(String k) => coverage[k] = (coverage[k] ?? 0) + 1;

void main() {
  group('지뢰 엔진 ↔ 기준 엔진 무작위 대조', () {
    for (final d in Difficulty.values) {
      test('${d.name}: 300판 × 최대 400수 (열기·깃발·코드·범위 밖)', () {
        final cfg = MinesConfig.of(d);
        final n = cfg.rows * cfg.cols;
        for (var seed = 0; seed < 300; seed++) {
          final pick = Random(seed * 7 + 1);
          final e = MinesEngine(d, random: Random(seed));
          final r = RefMines(cfg.rows, cfg.cols, cfg.mines);
          final rr = Random(seed);
          // 첫 열기 전에 깃발 몇 개(첫 칸 둘레 포함 가능).
          for (var k = 0; k < pick.nextInt(4); k++) {
            final i = pick.nextInt(n);
            expect(e.toggleFlag(i), r.flag(i ~/ cfg.cols, i % cfg.cols));
            hit('첫 열기 전 깃발');
          }
          for (var step = 0; step < 400; step++) {
            final kind = pick.nextInt(10);
            // 영리한 봇: 절반은 안전한 칸을 골라 끝까지 가게 한다.
            var i = pick.nextInt(n);
            if (r.started && kind < 5) {
              final safe = [
                for (var j = 0; j < n; j++)
                  if (r.st[j ~/ cfg.cols][j % cfg.cols] == 'c' &&
                      !r.mine[j ~/ cfg.cols][j % cfg.cols])
                    j,
              ];
              if (safe.isNotEmpty) i = safe[pick.nextInt(safe.length)];
            }
            final row = i ~/ cfg.cols, col = i % cfg.cols;
            bool a, b;
            if (kind < 6) {
              a = e.open(i);
              b = r.open(row, col, rr);
              hit(a ? '열기 성공' : '열기 무시');
            } else if (kind < 8) {
              a = e.toggleFlag(i);
              b = r.flag(row, col);
              hit(a ? '깃발 바뀜' : '깃발 무시');
            } else {
              a = e.chord(i);
              b = r.chord(row, col);
              hit(a ? '코드 성공' : '코드 무시');
            }
            expect(a, b, reason: 'seed $seed step $step kind $kind i $i');
            expectSame(e, r, 'seed $seed step $step');
            if (e.isOver) {
              hit('끝: ${e.status.name}');
              // 끝난 판에서는 모든 입력이 무시된다.
              for (var j = 0; j < n; j += 7) {
                expect(e.open(j), isFalse);
                expect(e.toggleFlag(j), isFalse);
                expect(e.chord(j), isFalse);
              }
              expectSame(e, r, 'seed $seed 끝난 뒤');
              break;
            }
          }
          // 범위 밖은 언제나 무시.
          for (final bad in [-1, n, n + 100, -1000]) {
            expect(e.open(bad), isFalse);
            expect(e.toggleFlag(bad), isFalse);
            expect(e.chord(bad), isFalse);
            expect(e.isOpen(bad), isFalse);
            expect(e.isMine(bad), isFalse);
            expect(e.adjacent(bad), 0);
          }
        }
      });
    }

    test('무작위 대조가 중요한 경우를 실제로 지나갔다(덮임)', () {
      for (final k in [
        '첫 열기 전 깃발',
        '열기 성공',
        '열기 무시',
        '깃발 바뀜',
        '깃발 무시',
        '코드 성공',
        '코드 무시',
        '끝: won',
        '끝: lost',
      ]) {
        expect(coverage[k] ?? 0, greaterThan(0), reason: k);
      }
    });
  });

  group('첫 열기 안전', () {
    test('모든 난이도 × 모든 칸 × seed 0~19: 그 칸·둘레 지뢰 0, 지뢰 수 정확, 같은 seed 같은 판', () {
      for (final d in Difficulty.values) {
        final cfg = MinesConfig.of(d);
        final n = cfg.rows * cfg.cols;
        for (var i = 0; i < n; i++) {
          for (var seed = 0; seed < 20; seed++) {
            final e = MinesEngine(d, random: Random(seed));
            expect(e.isMine(i), isFalse);
            expect(e.open(i), isTrue);
            expect(e.status, MinesStatus.playing);
            expect(e.isMine(i), isFalse);
            expect(e.adjacent(i), 0, reason: '첫 칸은 늘 0이라 퍼진다');
            for (final a in e.neighbors(i)) {
              expect(e.isMine(a), isFalse);
              expect(e.isOpen(a), isTrue, reason: '둘레는 퍼지기로 열린다');
            }
            var total = 0;
            for (var j = 0; j < n; j++) {
              if (e.isMine(j)) total++;
            }
            expect(total, cfg.mines);
            final again = MinesEngine(d, random: Random(seed))..open(i);
            expect(again.toJson()['mines'], e.toJson()['mines']);
          }
        }
      }
    });

    test('지뢰 자리는 고르게 나온다(첫 칸 둘레 밖 칸마다 확률 ≈ 같음)', () {
      // 쉬움, 가운데(40) 첫 열기 → 남은 72칸에 10개: 칸마다 10/72.
      const trials = 20000;
      final counts = List.filled(81, 0);
      for (var s = 0; s < trials; s++) {
        final e = MinesEngine(Difficulty.easy, random: Random(s))..open(40);
        for (var j = 0; j < 81; j++) {
          if (e.isMine(j)) counts[j]++;
        }
      }
      const p = 10 / 72;
      final sd = sqrt(trials * p * (1 - p));
      for (var j = 0; j < 81; j++) {
        final r = j ~/ 9, c = j % 9;
        if ((r - 4).abs() <= 1 && (c - 4).abs() <= 1) {
          expect(counts[j], 0);
        } else {
          expect(
            (counts[j] - trials * p).abs(),
            lessThan(5 * sd),
            reason: '$j',
          );
        }
      }
    });

    test('첫 칸 둘레에 꽂은 깃발은 배치에 영향 없고 깃발은 퍼지기로 열리지 않는다', () {
      final e = MinesEngine(Difficulty.hard, random: Random(3));
      // 가운데(7,7)=105 둘레에 깃발 2개.
      e.toggleFlag(90);
      e.toggleFlag(120);
      expect(e.open(105), isTrue);
      expect(e.isMine(90), isFalse);
      expect(e.isMine(120), isFalse);
      expect(e.isFlagged(90), isTrue);
      expect(e.isOpen(90), isFalse);
      expect(e.isFlagged(120), isTrue);
    });
  });

  group('큰 빈 영역 퍼지기', () {
    for (final corner in [0, 13, 182, 195]) {
      test('14×14에 지뢰 36개를 구석 $corner 덩어리로 모은 판: 반대쪽을 열면 한 번에 끝까지 퍼짐', () {
        // 어려움 지뢰 수는 36이라 지뢰 하나뿐인 판은 저장으로 넣을 수 없다 →
        // 36개를 한 구석 덩어리에 모으고 나머지 큰 빈 영역을 연다.
        final mines = <int>{};
        final cr = corner ~/ 14, cc = corner % 14;
        for (var r = 0; r < 14 && mines.length < 36; r++) {
          for (var c = 0; c < 14 && mines.length < 36; c++) {
            final rr = cr == 0 ? r : 13 - r, ccol = cc == 0 ? c : 13 - c;
            if (r < 6 && c < 6) mines.add(rr * 14 + ccol);
          }
        }
        expect(mines.length, 36);
        final far = 195 - corner;
        // 열린 칸이 하나는 있어야 하므로 먼 칸 하나를 열어 둔 상태에서 시작하지 않고,
        // 그 옆 칸을 열린 상태로 주입한 뒤 다른 0칸을 연다.
        final seedOpen = far;
        final e = minesFrom(
          minesState(Difficulty.hard, mines: mines, open: {seedOpen}),
          Difficulty.hard,
        );
        final r = RefMines(14, 14, 36);
        for (final m in mines) {
          r.mine[m ~/ 14][m % 14] = true;
        }
        r.started = true;
        r.st[seedOpen ~/ 14][seedOpen % 14] = 'o';
        // 이웃 칸(아직 닫힘)을 연다.
        final next = e.neighbors(seedOpen).firstWhere((a) => !e.isOpen(a));
        final sw = Stopwatch()..start();
        expect(e.open(next), isTrue);
        r.open(next ~/ 14, next % 14, Random(0));
        sw.stop();
        expectSame(e, r, '퍼지기 $corner');
        expect(e.status, MinesStatus.won, reason: '지뢰 덩어리 밖은 모두 열려 이김');
        expect(e.openedSafe, 196 - 36);
        expect(sw.elapsedMilliseconds, lessThan(200));
      });
    }

    test('퍼지기는 BFS에서 칸을 한 번씩만 연다(openedSafe = 실제 열린 칸 수)', () {
      for (var seed = 0; seed < 200; seed++) {
        final e = MinesEngine(Difficulty.hard, random: Random(seed))..open(97);
        var real = 0;
        for (var j = 0; j < 196; j++) {
          if (e.isOpen(j)) real++;
        }
        expect(e.openedSafe, real);
      }
    });

    test('_spread는 재귀 함수가 아니다(소스 확인)', () {
      // 재귀 깊이 문제(스택 넘침)를 막기 위한 계획 B-2 규칙.
      // 엔진 소스에서 _spread 안에서 _spread를 다시 부르지 않는지 본다.
      final src = minesEngineSource();
      final body = src.substring(src.indexOf('void _spread('));
      final end = body.indexOf('\n  }\n');
      expect(body.substring(20, end).contains('_spread('), isFalse);
    });
  });

  group('코드(chord)와 틀린 깃발', () {
    test('틀린 깃발로 코드 → 짐, 이번에 연 지뢰 모두 exploded, 틀린 깃발 표시', () {
      // 쉬움: 지뢰 0~9(0행 전부 + 1행 0). 칸 19(2행 1열)은 둘레 지뢰 1개(9)... 아님.
      // 칸 10(1행 1열): 둘레 0,1,2,9,11,18,19,20 → 지뢰 0,1,2,9 = 4.
      final mines = easyTopMines;
      final open = easyOpenAllBut(mines, {11, 18, 19, 20, 12, 21});
      final e = minesFrom(
        minesState(
          Difficulty.easy,
          mines: mines,
          open: open,
          flags: {11, 18, 19, 20}, // 모두 틀린 깃발(4개 = 숫자 4)
        ),
        Difficulty.easy,
      );
      expect(e.adjacent(10), 4);
      expect(e.chord(10), isTrue);
      expect(e.status, MinesStatus.lost);
      for (final m in [0, 1, 2, 9]) {
        expect(e.isExploded(m), isTrue, reason: '$m');
      }
      for (final f in [11, 18, 19, 20]) {
        expect(e.isWrongFlag(f), isTrue);
      }
      expect(e.isExploded(3), isFalse);
      expect(e.isMine(3), isTrue);
    });

    test('깃발 수가 숫자와 다르면 아무것도 안 함(많아도·적어도)', () {
      final mines = easyTopMines;
      final open = easyOpenAllBut(mines, {11, 18, 19, 20, 12, 21});
      for (final flags in [
        <int>{},
        {11},
        {11, 18, 19},
        {0, 1, 2, 9, 11}, // 깃발은 닫힌 칸만이라 0,1,2,9 깃발 + 11 = 5
      ]) {
        final e = minesFrom(
          minesState(Difficulty.easy, mines: mines, open: open, flags: flags),
          Difficulty.easy,
        );
        final before = jsonEncode(e.toJson());
        expect(e.chord(10), isFalse);
        expect(jsonEncode(e.toJson()), before);
      }
    });
  });

  group('저장 퍼징', () {
    test('무작위로 망가뜨린 state 20000개: 던지지 않고, 살린 판은 불변식을 지킨다', () {
      final rnd = Random(42);
      final base = (MinesEngine(
        Difficulty.easy,
        random: Random(1),
      )..open(40)).toJson();
      final bads = <Object?>[
        null,
        1,
        -1,
        1.5,
        '',
        'x',
        true,
        <Object?>[],
        <String, Object?>{},
        '1' * 81,
        'o' * 81,
        'f' * 81,
        '0' * 80,
        double.nan,
        9.0,
      ];
      var revived = 0;
      for (var k = 0; k < 20000; k++) {
        final m = Map<String, Object?>.from(base);
        final keys = ['rows', 'cols', 'count', 'mines', 'cells', 'flagMode'];
        final key = keys[rnd.nextInt(keys.length)];
        if (rnd.nextBool()) {
          m[key] = bads[rnd.nextInt(bads.length)];
        } else if (m[key] is String) {
          final s = (m[key] as String).split('');
          final pos = rnd.nextInt(s.length);
          s[pos] = const ['0', '1', 'c', 'o', 'f', 'z', ''][rnd.nextInt(7)];
          m[key] = s.join();
        } else {
          m.remove(key);
        }
        final e = MinesEngine.fromJson(
          m,
          difficulty: Difficulty.easy,
          random: Random(k),
        );
        if (e == null) continue;
        revived++;
        var mines = 0, open = 0, flags = 0;
        for (var j = 0; j < 81; j++) {
          if (e.isMine(j)) mines++;
          if (e.isOpen(j)) open++;
          if (e.isFlagged(j)) flags++;
          expect(e.isOpen(j) && e.isMine(j), isFalse);
        }
        expect(mines, 10);
        expect(open, e.openedSafe);
        expect(open, greaterThan(0));
        expect(open, lessThan(71));
        expect(flags, e.flagCount);
        expect(e.status, MinesStatus.playing);
        expect(e.started, isTrue);
      }
      expect(revived, greaterThan(0));
    });

    test('다른 난이도의 저장은 모두 null', () {
      for (final from in Difficulty.values) {
        final st = (MinesEngine(from, random: Random(1))..open(0)).toJson();
        for (final to in Difficulty.values) {
          final e = MinesEngine.fromJson(st, difficulty: to, random: Random(1));
          if (from == to) {
            expect(e, isNotNull);
          } else {
            expect(e, isNull);
          }
        }
      }
    });

    test('왕복 후 기준 엔진과 같은 상태로 계속 진행', () {
      for (var seed = 0; seed < 100; seed++) {
        final pick = Random(seed);
        final e = MinesEngine(Difficulty.normal, random: Random(seed))
          ..open(pick.nextInt(144));
        for (var k = 0; k < 10 && !e.isOver; k++) {
          e.toggleFlag(pick.nextInt(144));
          final j = pick.nextInt(144);
          if (!e.isMine(j)) e.open(j);
        }
        if (e.isOver) continue;
        final back = MinesEngine.fromJson(
          jsonDecode(jsonEncode(e.toJson())),
          difficulty: Difficulty.normal,
          random: Random(0),
        )!;
        expect(jsonEncode(back.toJson()), jsonEncode(e.toJson()));
        expect(back.openedSafe, e.openedSafe);
        expect(back.flagCount, e.flagCount);
        for (var j = 0; j < 144; j++) {
          expect(back.adjacent(j), e.adjacent(j));
        }
      }
    });
  });
}

/// 엔진 소스 글(재귀 검사용).
String minesEngineSource() =>
    File('lib/src/games/mines/mines_engine.dart').readAsStringSync();
