// M4 검정: 솔리테어 엔진을 계획 글만 보고 따로 짠 기준 엔진과 무작위로 대조한다.
import 'dart:convert';
import 'dart:math';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/solitaire/cards.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';
import 'package:game/src/games/solitaire/solitaire_layout.dart';

// ---------------------------------------------------------------------------
// 기준 엔진: 더미마다 (카드, 앞면) 목록, 되돌리기는 상태 통째 복사본.
// 카드는 (무늬 s, 숫자 r)로 따로 계산한다(엔진의 cards.dart를 쓰지 않음).
// ---------------------------------------------------------------------------

int rSuit(int id) => id ~/ 13; // 0 하트 1 스페이드 2 다이아 3 클로버
int rRank(int id) => id % 13 + 1;
bool rRed(int id) => rSuit(id) == 0 || rSuit(id) == 2;

class RefCard {
  RefCard(this.id, this.up);
  final int id;
  bool up;
  RefCard copy() => RefCard(id, up);
}

class RefState {
  List<int> stock = []; // 마지막이 맨 위
  List<int> waste = [];
  List<List<int>> found = List.generate(4, (_) => <int>[]); // 카드 번호들
  List<List<RefCard>> cols = List.generate(7, (_) => <RefCard>[]);

  RefState copy() => RefState()
    ..stock = List.of(stock)
    ..waste = List.of(waste)
    ..found = [for (final f in found) List.of(f)]
    ..cols = [
      for (final c in cols) [for (final x in c) x.copy()],
    ];
}

class Ref {
  Ref.fromEngine(SolitaireEngine e) {
    s.stock = List.of(e.stockCards);
    s.waste = List.of(e.wasteCards);
    for (var k = 0; k < 4; k++) {
      s.found[k] = [
        for (var r = 1; r <= e.foundationCount(Suit.values[k]); r++)
          k * 13 + r - 1,
      ];
    }
    for (var c = 0; c < 7; c++) {
      final cards = e.column(c);
      s.cols[c] = [
        for (var i = 0; i < cards.length; i++)
          RefCard(cards[i], i >= e.faceDownCount(c)),
      ];
    }
    moves = e.moves;
  }

  RefState s = RefState();
  final List<RefState> history = [];
  int moves = 0;

  bool get won => s.found.every((f) => f.length == 13);

  void _remember() {
    history.add(s.copy());
    if (history.length > 1000) history.removeAt(0);
  }

  bool draw() {
    if (won) return false;
    if (s.stock.isEmpty && s.waste.isEmpty) return false;
    _remember();
    if (s.stock.isNotEmpty) {
      s.waste.add(s.stock.removeLast());
    } else {
      // 버림 맨 아래가 덱 맨 위 → 다시 넘기면 처음과 같은 순서.
      while (s.waste.isNotEmpty) {
        s.stock.add(s.waste.removeLast());
      }
    }
    moves++;
    return true;
  }

  /// 출발에서 옮길 카드들(없으면 null).
  List<int>? cardsFrom(int from, int index) {
    if (from == 1) {
      return s.waste.isNotEmpty && index == s.waste.length - 1
          ? [s.waste.last]
          : null;
    }
    if (from >= 2 && from <= 5) {
      final f = s.found[from - 2];
      return f.isNotEmpty && index == f.length - 1 ? [f.last] : null;
    }
    if (from >= 6 && from <= 12) {
      final c = s.cols[from - 6];
      if (index < 0 || index >= c.length || !c[index].up) return null;
      return [for (final x in c.sublist(index)) x.id];
    }
    return null;
  }

  bool accepts(int to, List<int> cards) {
    if (to >= 2 && to <= 5) {
      if (cards.length != 1) return false;
      final f = s.found[to - 2];
      return rSuit(cards[0]) == to - 2 && rRank(cards[0]) == f.length + 1;
    }
    if (to >= 6 && to <= 12) {
      final c = s.cols[to - 6];
      if (c.isEmpty) return rRank(cards[0]) == 13;
      final top = c.last.id;
      return rRed(top) != rRed(cards[0]) && rRank(cards[0]) == rRank(top) - 1;
    }
    return false;
  }

  bool canMove(int from, int index, int to) {
    if (won || from == to) return false;
    final cards = cardsFrom(from, index);
    return cards != null && accepts(to, cards);
  }

  bool move(int from, int index, int to) {
    if (!canMove(from, index, to)) return false;
    _remember();
    final cards = cardsFrom(from, index)!;
    if (from == 1) {
      s.waste.removeLast();
    } else if (from <= 5) {
      s.found[from - 2].removeLast();
    } else {
      final c = s.cols[from - 6];
      c.removeRange(index, c.length);
      if (c.isNotEmpty && !c.last.up) c.last.up = true;
    }
    if (to <= 5) {
      s.found[to - 2].add(cards[0]);
    } else {
      s.cols[to - 6].addAll([for (final id in cards) RefCard(id, true)]);
    }
    moves++;
    return true;
  }

  int? autoTarget(int from, int index) {
    if (won) return null;
    if (from != 1 && !(from >= 6 && from <= 12)) return null;
    final cards = cardsFrom(from, index);
    if (cards == null) return null;
    if (cards.length == 1 && accepts(2 + rSuit(cards[0]), cards)) {
      return 2 + rSuit(cards[0]);
    }
    for (var c = 0; c < 7; c++) {
      if (6 + c == from || s.cols[c].isEmpty) continue;
      if (accepts(6 + c, cards)) return 6 + c;
    }
    final alreadyBottomKing = from >= 6 && index == 0;
    if (rRank(cards[0]) == 13 && !alreadyBottomKing) {
      for (var c = 0; c < 7; c++) {
        if (6 + c != from && s.cols[c].isEmpty) return 6 + c;
      }
    }
    return null;
  }

  bool tap(int from, int index) {
    final to = autoTarget(from, index);
    return to != null && move(from, index, to);
  }

  bool undo() {
    if (won || history.isEmpty) return false;
    s = history.removeLast();
    return true;
  }

  bool get canAutoFinish => !won && s.cols.every((c) => c.every((x) => x.up));

  /// 모든 (출발, 자리, 도착) 중 놓을 수 있는 것.
  List<(int, int, int)> legalMoves() {
    final out = <(int, int, int)>[];
    for (var from = 1; from <= 12; from++) {
      final n = from == 1
          ? s.waste.length
          : from <= 5
          ? s.found[from - 2].length
          : s.cols[from - 6].length;
      for (var i = 0; i < n; i++) {
        for (var to = 2; to <= 12; to++) {
          if (canMove(from, i, to)) out.add((from, i, to));
        }
      }
    }
    return out;
  }
}

/// 엔진과 기준이 같은 상태인지(다르면 이유).
String? diff(SolitaireEngine e, Ref r, {bool undoDepth = true}) {
  if (!listEquals(e.stockCards, r.s.stock)) return 'stock';
  if (!listEquals(e.wasteCards, r.s.waste)) return 'waste';
  for (var k = 0; k < 4; k++) {
    if (e.foundationCount(Suit.values[k]) != r.s.found[k].length) {
      return 'found $k';
    }
    if (!listEquals(e.pileCards(2 + k), r.s.found[k])) return 'foundCards $k';
  }
  for (var c = 0; c < 7; c++) {
    final rc = r.s.cols[c];
    if (!listEquals(e.column(c), [for (final x in rc) x.id])) return 'col $c';
    final down = rc.where((x) => !x.up).length;
    // 기준은 뒷면이 늘 아래쪽에 모여 있어야 한다.
    for (var i = 0; i < rc.length; i++) {
      if (rc[i].up != (i >= down)) return 'ref col $c 뒷면 위치';
    }
    if (e.faceDownCount(c) != down) return 'down $c';
  }
  if (e.moves != r.moves) return 'moves ${e.moves} != ${r.moves}';
  if (e.isWon != r.won) return 'isWon';
  if (e.canAutoFinish != r.canAutoFinish) return 'canAutoFinish';
  if (e.cardsLeft != 52 - r.s.found.fold(0, (a, f) => a + f.length)) {
    return 'cardsLeft';
  }
  if (undoDepth && e.canUndo != (!r.won && r.history.isNotEmpty)) {
    return 'canUndo';
  }
  return null;
}

/// 52장 보존과 열 규칙(모든 동작 뒤).
void checkInvariants(SolitaireEngine e) {
  final seen = <int>[
    ...e.stockCards,
    ...e.wasteCards,
    for (var p = 2; p <= 5; p++) ...e.pileCards(p),
    for (var c = 0; c < 7; c++) ...e.column(c),
  ]..sort();
  expect(seen, List.generate(52, (i) => i), reason: '52장 한 번씩');
  for (var c = 0; c < 7; c++) {
    final col = e.column(c);
    final d = e.faceDownCount(c);
    expect(d >= 0 && d <= col.length, isTrue);
    if (col.isNotEmpty) expect(d < col.length, isTrue, reason: '맨 위 앞면');
    for (var i = d; i < col.length - 1; i++) {
      expect(stacksOn(col[i + 1], col[i]), isTrue, reason: '열 $c 묶음');
    }
  }
}

/// 엔진·기준 모두에서 무작위 판을 진행하며 매 동작 비교.
/// [smart]면 모으는 곳·뒷면 드러내기를 먼저 고른다(끝까지 가는 판이 생기게).
int playRandom(
  int seed, {
  required int steps,
  required bool smart,
  void Function(SolitaireEngine e, Ref r, int step)? each,
  Map<String, int>? hits,
}) {
  final rnd = Random(seed);
  final e = SolitaireEngine.deal(Random(seed * 7919 + 1));
  final r = Ref.fromEngine(e);
  void hit(String k) => hits?.update(k, (v) => v + 1, ifAbsent: () => 1);
  var step = 0;
  for (; step < steps && !e.isWon; step++) {
    final roll = rnd.nextInt(100);
    String what;
    bool a, b;
    if (e.canAutoFinish && rnd.nextInt(4) == 0) {
      final before = e.cardsLeft;
      final movesBefore = e.moves;
      final startCols = [for (var c = 0; c < 7; c++) e.column(c)];
      final startDeck = {...e.stockCards, ...e.wasteCards};
      final startFound = [
        for (var k = 0; k < 4; k++) e.pileCards(2 + k).length,
      ];
      final flown = e.autoFinish();
      expect(e.isWon, isTrue, reason: 'autoFinish는 늘 이긴다 seed $seed');
      expect(flown.length, before);
      expect(e.moves, movesBefore + before);
      expect(e.canUndo, isFalse);
      // 날아간 순서가 모으는 곳 규칙대로이고 출발이 맞는지.
      final count = List.of(startFound);
      for (final f in flown) {
        final s = rSuit(f.card);
        expect(f.to, 2 + s);
        expect(rRank(f.card), count[s] + 1);
        count[s]++;
        if (f.from == 1) {
          expect(startDeck.contains(f.card), isTrue);
        } else {
          expect(startCols[f.from - 6].contains(f.card), isTrue);
        }
      }
      hit('autoFinish');
      checkInvariants(e);
      expect(e.drawOrRecycle(), isFalse);
      expect(e.undo(), isFalse);
      return step;
    }
    if (roll < 22) {
      what = 'draw';
      a = e.drawOrRecycle();
      b = r.draw();
      hit(r.s.stock.isEmpty && r.s.waste.isEmpty ? 'draw-empty' : 'draw');
      if (a && r.s.waste.isEmpty) hit('recycle');
    } else if (roll < 30) {
      what = 'undo';
      a = e.undo();
      b = r.undo();
      hit(a ? 'undo' : 'undo-none');
    } else if (roll < 55 || smart) {
      // 탭: 아무 더미·아무 자리(틀린 곳 포함).
      final legal = r.legalMoves();
      if (smart && legal.isNotEmpty && rnd.nextInt(3) > 0) {
        // 모으는 곳 > 뒷면 드러내기 > 나머지.
        legal.sort((x, y) {
          int score((int, int, int) m) {
            if (m.$3 <= 5) return 3;
            if (m.$1 >= 6) {
              final c = r.s.cols[m.$1 - 6];
              if (m.$2 > 0 && !c[m.$2 - 1].up) return 2;
              if (m.$2 == 0 && rRank(c[0].id) == 13) return -1;
            }
            if (m.$1 <= 5 && m.$1 >= 2) return -2;
            return 0;
          }

          return score(y).compareTo(score(x));
        });
        final m = legal.first;
        if (m.$1 >= 2 && m.$1 <= 5 || (m.$1 >= 6 && m.$2 == 0 && m.$3 >= 6)) {
          what = 'draw';
          a = e.drawOrRecycle();
          b = r.draw();
        } else {
          what = 'move $m';
          a = e.move(m.$1, m.$2, m.$3);
          b = r.move(m.$1, m.$2, m.$3);
          hit('move-smart');
        }
      } else if (smart && rnd.nextBool()) {
        what = 'draw';
        a = e.drawOrRecycle();
        b = r.draw();
      } else {
        final from = rnd.nextInt(14) - 1; // −1~12
        final index = rnd.nextInt(22) - 1;
        what = 'tap $from $index';
        final ta = e.autoTarget(from, index);
        final tb = r.autoTarget(from, index);
        expect(ta, tb, reason: 'autoTarget $from $index seed $seed step $step');
        if (tb != null) {
          final kind = tb <= 5
              ? 'found'
              : (r.s.cols[tb - 6].isEmpty ? 'empty' : 'col');
          hit('tap-to-$kind');
        }
        a = e.tap(from, index);
        b = r.tap(from, index);
      }
    } else if (roll < 85) {
      final legal = r.legalMoves();
      if (legal.isEmpty) {
        what = 'draw';
        a = e.drawOrRecycle();
        b = r.draw();
      } else {
        final m = legal[rnd.nextInt(legal.length)];
        what = 'move $m';
        a = e.move(m.$1, m.$2, m.$3);
        b = r.move(m.$1, m.$2, m.$3);
        hit(
          'move-${m.$1 == 1
              ? 'waste'
              : m.$1 <= 5
              ? 'found'
              : 'col'}-${m.$3 <= 5 ? 'found' : 'col'}',
        );
      }
    } else {
      // 아무 세 값(대부분 틀림).
      final from = rnd.nextInt(16) - 2;
      final index = rnd.nextInt(24) - 2;
      final to = rnd.nextInt(16) - 2;
      what = 'raw $from $index $to';
      expect(e.canMove(from, index, to), r.canMove(from, index, to));
      a = e.move(from, index, to);
      b = r.move(from, index, to);
      hit(a ? 'raw-ok' : 'raw-no');
    }
    expect(a, b, reason: '$what 결과 seed $seed step $step');
    final d = diff(e, r);
    expect(d, isNull, reason: '$what 뒤 $d seed $seed step $step');
    if (step % 25 == 0) {
      checkInvariants(e);
      for (var from = -1; from <= 13; from++) {
        for (var index = -1; index <= 20; index++) {
          expect(e.autoTarget(from, index), r.autoTarget(from, index));
          for (var to = -1; to <= 13; to++) {
            if (e.canMove(from, index, to) != r.canMove(from, index, to)) {
              fail('canMove $from $index $to seed $seed step $step');
            }
          }
        }
      }
    }
    each?.call(e, r, step);
    if (e.isWon) hit('won-by-move');
  }
  return step;
}

Map<String, Object?> roundTrip(SolitaireEngine e) =>
    (jsonDecode(jsonEncode(e.toJson())) as Map).cast<String, Object?>();

void main() {
  test('엔진 ↔ 기준 엔진: 무작위 600판 × 최대 600동작(이동 합법성 전부·탭 우선순위·덱·되돌리기·자동 정리)', () {
    final hits = <String, int>{};
    for (var seed = 0; seed < 600; seed++) {
      playRandom(seed, steps: 600, smart: seed.isOdd, hits: hits);
    }
    // 경우들이 실제로 지나갔는지(덮임).
    for (final k in [
      'draw',
      'recycle',
      'undo',
      'undo-none',
      'tap-to-found',
      'tap-to-col',
      'tap-to-empty',
      'move-waste-found',
      'move-waste-col',
      'move-col-found',
      'move-col-col',
      'move-found-col',
      'raw-no',
      'autoFinish',
    ]) {
      expect(hits[k] ?? 0, greaterThan(0), reason: '덮임 $k: $hits');
    }
  });

  test('되돌리기 끝까지 = 처음 배치(1000 미만 동작 판 200개), 되돌리기는 이동 수를 바꾸지 않음', () {
    for (var seed = 0; seed < 200; seed++) {
      SolitaireEngine? lastOrNull;
      playRandom(
        seed + 10000,
        steps: 400,
        smart: false,
        each: (e, r, s) => lastOrNull = e,
      );
      // playRandom의 판은 seed+10000으로 나눴으므로 그 처음 배치를 다시 만든다.
      final first = SolitaireEngine.deal(Random((seed + 10000) * 7919 + 1));
      final last = lastOrNull;
      if (last == null || last.isWon) continue;
      final moves = last.moves;
      var n = 0;
      while (last.undo()) {
        n++;
        checkInvariants(last);
      }
      expect(last.moves, moves);
      final a = last.toJson()
        ..remove('moves')
        ..remove('undo');
      final b = first.toJson()
        ..remove('moves')
        ..remove('undo');
      // 되돌리기 상한(1000) 안이면 처음 배치로 돌아간다.
      if (n < 1000) expect(a, b, reason: 'seed $seed');
    }
  });

  test('되돌리기 상한 1000: 덱만 3000번 넘긴 뒤 정확히 1000번 되돌아가고 그 상태가 맞다', () {
    final e = SolitaireEngine.deal(Random(5));
    final r = Ref.fromEngine(e);
    for (var i = 0; i < 3000; i++) {
      expect(e.drawOrRecycle(), r.draw());
    }
    expect(e.undoDepth, 1000);
    var n = 0;
    while (e.undo()) {
      expect(r.undo(), isTrue);
      n++;
    }
    expect(n, 1000);
    expect(diff(e, r, undoDepth: false), isNull);
  });

  test('저장 왕복: 무작위 300판의 아무 순간 → 같은 상태·같은 되돌리기 결과(기준과 대조)', () {
    for (var seed = 0; seed < 300; seed++) {
      playRandom(
        seed + 20000,
        steps: 200,
        smart: seed.isEven,
        each: (e, r, step) {
          if (step % 37 != 5) return;
          final back = SolitaireEngine.fromJson(roundTrip(e));
          expect(back, isNotNull, reason: 'seed $seed step $step');
          expect(back!.toJson(), e.toJson());
          // 되살린 판과 원래 판을 끝까지 되돌리며 같은지.
          final probe = SolitaireEngine.fromJson(roundTrip(e))!;
          final r2 = Ref.fromEngine(probe)
            ..history.addAll(r.history.map((s) => s.copy()));
          var k = 0;
          while (probe.undo()) {
            expect(r2.undo(), isTrue);
            expect(diff(probe, r2, undoDepth: false), isNull);
            k++;
          }
          expect(k, e.undoDepth);
        },
      );
    }
  });

  test(
    'fromJson 되돌리기 검사: 되돌리기 목록을 무작위로 망가뜨리면 비우거나, 살리면 끝까지 맞게 되돌아감(5000번)',
    () {
      final rnd = Random(77);
      var kept = 0, dropped = 0;
      for (var t = 0; t < 5000; t++) {
        SolitaireEngine? snapOrNull;
        playRandom(
          t % 300 + 30000,
          steps: 30 + t % 120,
          smart: false,
          each: (e, r, s) => snapOrNull = e,
        );
        final snap = snapOrNull;
        if (snap == null || snap.isWon) continue;
        final json = roundTrip(snap);
        final undo = List<int>.of((json['undo'] as List).cast<int>());
        if (undo.isEmpty) {
          undo.addAll(
            List.generate(1 + rnd.nextInt(5), (_) => rnd.nextInt(1 << 16)),
          );
        } else {
          final kind = rnd.nextInt(4);
          final i = rnd.nextInt(undo.length);
          switch (kind) {
            case 0:
              undo[i] = rnd.nextInt(1 << 16);
            case 1:
              undo[i] ^= 1 << rnd.nextInt(16);
            case 2:
              undo.insert(i, rnd.nextInt(1 << 16));
            default:
              undo.removeAt(i);
          }
        }
        json['undo'] = undo;
        final e = SolitaireEngine.fromJson(json);
        expect(e, isNotNull, reason: '판은 살아야 한다');
        if (e!.undoDepth == 0) {
          dropped++;
          continue;
        }
        kept++;
        expect(e.undoDepth, undo.length);
        var n = 0;
        while (e.undo()) {
          n++;
          checkInvariants(e);
        }
        expect(n, undo.length, reason: '살린 되돌리기는 끝까지 된다');
      }
      expect(kept, greaterThan(0));
      expect(dropped, greaterThan(0));
    },
  );

  test('회귀: 되돌리면 열 맨 위가 뒷면이 되는 거짓 되돌리기 기록은 fromJson이 버린다', () {
    // 열 0: 뒷면 3c + 앞면 7h. 기록: "버림 → 열 0으로 1장"(되돌리면 7h가 버림으로 가고 3c가 맨 위 뒷면).
    final c3 = 3 * 13 + 2, h7 = 6;
    final rest = [
      for (var i = 0; i < 52; i++)
        if (i != c3 && i != h7) i,
    ];
    final fake = 2 | 1 << 2 | 6 << 6 | 1 << 10;
    final e = SolitaireEngine.fromJson({
      'stock': rest,
      'waste': <int>[],
      'found': [0, 0, 0, 0],
      'cols': [
        [c3, h7],
        [],
        [],
        [],
        [],
        [],
        [],
      ],
      'down': [1, 0, 0, 0, 0, 0, 0],
      'moves': 1,
      'undo': [fake],
    });
    expect(e, isNotNull, reason: '판은 살린다');
    expect(e!.undoDepth, 0, reason: '맞지 않는 되돌리기는 비운다');
    expect(e.undo(), isFalse);
    checkInvariants(e);
    // 같은 판에서 진짜로 둔 "버림 → 열" 기록은 살아 있어야 한다.
    final live = SolitaireEngine.fromJson({
      'stock': [
        for (final i in rest)
          if (i != cardId(Suit.club, 6)) i,
      ],
      'waste': [cardId(Suit.club, 6)],
      'found': [0, 0, 0, 0],
      'cols': [
        [c3, h7],
        [],
        [],
        [],
        [],
        [],
        [],
      ],
      'down': [1, 0, 0, 0, 0, 0, 0],
      'moves': 0,
      'undo': <int>[],
    })!;
    expect(
      live.move(SolitaireEngine.waste, 0, SolitaireEngine.column0),
      isTrue,
    );
    final back = SolitaireEngine.fromJson(roundTrip(live))!;
    expect(back.undoDepth, 1);
    expect(back.undo(), isTrue);
    checkInvariants(back);
  });

  test('fromJson 퍼징 20000번: 예외 없이 null 또는 규칙을 지키는 판', () {
    final rnd = Random(11);
    final base = <Map<String, Object?>>[];
    for (var seed = 0; seed < 40; seed++) {
      playRandom(
        seed + 40000,
        steps: 150,
        smart: true,
        each: (e, r, s) {
          if (s % 50 == 0 && !e.isWon) base.add(roundTrip(e));
        },
      );
    }
    var valid = 0;
    for (var t = 0; t < 20000; t++) {
      final j = jsonDecode(jsonEncode(base[rnd.nextInt(base.length)])) as Map;
      final keys = ['stock', 'waste', 'found', 'cols', 'down', 'moves', 'undo'];
      final k = keys[rnd.nextInt(keys.length)];
      final v = j[k];
      switch (rnd.nextInt(7)) {
        case 0:
          j.remove(k);
        case 1:
          j[k] = ['x', 1.5, null, -1, 99, true][rnd.nextInt(6)];
        case 2:
          if (v is List && v.isNotEmpty) {
            final i = rnd.nextInt(v.length);
            if (v[i] is List && (v[i] as List).isNotEmpty) {
              final l = v[i] as List;
              l[rnd.nextInt(l.length)] = rnd.nextInt(60) - 4;
            } else {
              v[i] = rnd.nextInt(60) - 4;
            }
          }
        case 3:
          if (v is List && v.isNotEmpty) v.removeAt(rnd.nextInt(v.length));
        case 4:
          if (v is List) v.add(rnd.nextInt(60) - 4);
        case 5:
          if (v is List && v.length > 1) v.shuffle(rnd);
        default:
          j[k] = rnd.nextInt(1 << 20) - 1000;
      }
      SolitaireEngine? e;
      expect(() => e = SolitaireEngine.fromJson(j), returnsNormally);
      if (e != null) {
        valid++;
        checkInvariants(e!);
        expect(e!.isWon, isFalse);
        expect(e!.moves >= 0, isTrue);
        // 몇 동작이 예외 없이 된다.
        final r = Random(t);
        for (var s = 0; s < 20; s++) {
          e!.drawOrRecycle();
          e!.tap(6 + r.nextInt(7), r.nextInt(15));
          if (r.nextInt(3) == 0) e!.undo();
        }
        checkInvariants(e!);
      }
    }
    expect(valid, greaterThan(0));
  });

  test('자동 정리: 뒷면 없는 무작위 판 3000개(열 묶음 섞임)에서 늘 이기고, 이동 수 = 남은 카드', () {
    final rnd = Random(3);
    for (var t = 0; t < 3000; t++) {
      final found = List.generate(4, (_) => rnd.nextInt(14));
      if (found.every((n) => n == 13)) found[0] = 12;
      final rest = <int>[
        for (var s = 0; s < 4; s++)
          for (var r = found[s] + 1; r <= 13; r++) s * 13 + r - 1,
      ]..shuffle(rnd);
      final cols = List.generate(7, (_) => <int>[]);
      final deck = <int>[];
      for (final id in rest) {
        final c = rnd.nextInt(7);
        final col = cols[c];
        final ok = col.isEmpty
            ? rnd.nextInt(3) == 0
            : rRed(col.last) != rRed(id) && rRank(id) == rRank(col.last) - 1;
        if (ok && rnd.nextInt(4) > 0) {
          col.add(id);
        } else {
          deck.add(id);
        }
      }
      final cut = deck.isEmpty ? 0 : rnd.nextInt(deck.length + 1);
      final e = SolitaireEngine.fromJson({
        'stock': deck.sublist(0, cut),
        'waste': deck.sublist(cut),
        'found': found,
        'cols': cols,
        'down': List.filled(7, 0),
        'moves': 5,
        'undo': <int>[],
      })!;
      expect(e.canAutoFinish, isTrue);
      final left = e.cardsLeft;
      final flown = e.autoFinish();
      expect(e.isWon, isTrue, reason: 't $t');
      expect(flown.length, left);
      expect(e.moves, 5 + left);
      expect(e.canAutoFinish, isFalse);
      expect(e.autoFinish(), isEmpty);
    }
  });

  test('자동 정리 조건: 뒷면이 하나라도 있으면 false, 이긴 판이면 false', () {
    for (var seed = 0; seed < 200; seed++) {
      final e = SolitaireEngine.deal(Random(seed));
      expect(e.canAutoFinish, isFalse);
      expect(e.autoFinish(), isEmpty);
      expect(e.moves, 0);
    }
  });

  test('덱 다시 뒤집기: 두 바퀴째·세 바퀴째 같은 순서, 이동 수 +1씩, 되돌리면 버림으로', () {
    for (var seed = 0; seed < 100; seed++) {
      final e = SolitaireEngine.deal(Random(seed));
      final firstRound = <int>[];
      for (var i = 0; i < 24; i++) {
        e.drawOrRecycle();
        firstRound.add(e.wasteCards.last);
      }
      expect(e.stockCards, isEmpty);
      for (var round = 0; round < 2; round++) {
        expect(e.drawOrRecycle(), isTrue); // 다시 뒤집기
        expect(e.wasteCards, isEmpty);
        final again = <int>[];
        for (var i = 0; i < 24; i++) {
          e.drawOrRecycle();
          again.add(e.wasteCards.last);
        }
        expect(again, firstRound);
      }
      expect(e.moves, 24 * 3 + 2);
      e.drawOrRecycle(); // 다시 뒤집기
      expect(e.undo(), isTrue);
      expect(e.wasteCards.length, 24);
      expect(e.stockCards, isEmpty);
    }
  });

  group('판 위치 → 카드(hit)·놓을 곳(dropTarget)을 기준 계산과 대조', () {
    for (final size in const [
      Size(361, 560),
      Size(343, 420),
      Size(288, 300),
      Size(288, 180),
    ]) {
      test('${size.width}×${size.height}', () {
        final rnd = Random(size.width.toInt() + size.height.toInt());
        for (var seed = 0; seed < 80; seed++) {
          playRandom(
            seed + 50000,
            steps: 120,
            smart: true,
            each: (e, r, step) {
              if (step % 15 != 0) return;
              final l = SolitaireLayout(size, e);
              // 그리는 순서대로 보이는 카드 사각형(뒤가 위).
              final drawn = <(Rect, int, int)>[];
              void slot(int pile, Rect rect, int index) =>
                  drawn.add((rect, pile, index));
              final w = l.cardW, h = l.cardH, g = l.gap;
              final left = (size.width - (7 * w + 6 * g)) / 2;
              Rect at(int slotNo, double y) =>
                  Rect.fromLTWH(left + slotNo * (w + g), y, w, h);
              slot(0, at(0, 0), e.stockCards.length - 1);
              slot(1, at(1, 0), e.wasteCards.length - 1);
              for (var k = 0; k < 4; k++) {
                slot(2 + k, at(3 + k, 0), e.pileCards(2 + k).length - 1);
              }
              final colTop = h * 90 / 66;
              for (var c = 0; c < 7; c++) {
                final col = e.column(c);
                if (col.isEmpty) slot(6 + c, at(c, colTop), -1);
                for (var i = 0; i < col.length; i++) {
                  slot(6 + c, at(c, l.columnY(c, i)), i);
                }
              }
              for (var k = 0; k < 400; k++) {
                final p = Offset(
                  rnd.nextDouble() * size.width,
                  rnd.nextDouble() * size.height * 1.3,
                );
                (int, int)? want;
                for (final (rect, pile, index) in drawn) {
                  if (rect.contains(p)) want = (pile, index);
                }
                final got = l.hit(p);
                expect(
                  got == null ? null : (got.pile, got.index),
                  want,
                  reason: 'hit $p',
                );
                // 놓을 곳: 계획 B-5의 영역 정의 그대로.
                for (final count in [1, 3]) {
                  int? target;
                  if (count == 1) {
                    for (var k2 = 0; k2 < 4; k2++) {
                      if (at(3 + k2, 0).inflate(g / 2).contains(p)) {
                        target = 2 + k2;
                      }
                    }
                  }
                  if (target == null && p.dy >= colTop - g / 2) {
                    for (var c = 0; c < 7; c++) {
                      final x = left + c * (w + g);
                      if (p.dx >= x - g / 2 && p.dx <= x + w + g / 2) {
                        target = 6 + c;
                      }
                    }
                  }
                  expect(l.dropTarget(p, count: count), target);
                }
              }
              // 열 카드는 판 아래를 넘지 않는다(높이가 충분할 때).
              if (size.height >= 300) {
                for (var c = 0; c < 7; c++) {
                  final n = e.column(c).length;
                  if (n == 0) continue;
                  expect(
                    l.columnY(c, n - 1) + h,
                    lessThanOrEqualTo(size.height + 0.01),
                  );
                }
              }
            },
          );
        }
      });
    }
  });
}
