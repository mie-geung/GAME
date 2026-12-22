import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/solitaire/cards.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';

import 'support/solitaire_fixtures.dart';

const _stock = SolitaireEngine.stock;
const _waste = SolitaireEngine.waste;

/// 모든 카드가 정확히 한 번씩 있는지(52장 보존).
void expectAllCards(SolitaireEngine e) {
  final all = <int>[
    ...e.stockCards,
    ...e.wasteCards,
    for (var c = 0; c < 7; c++) ...e.column(c),
    for (final s in Suit.values) ...e.pileCards(fnd(s)),
  ]..sort();
  expect(all, List<int>.generate(52, (i) => i));
}

String snap(SolitaireEngine e) {
  final j = e.toJson()
    ..remove('undo')
    ..remove('moves');
  return jsonEncode(j);
}

/// 뒷면 없는 무작위 판(자동 정리 검사용).
Map<String, Object?> randomOpenBoard(Random r) {
  final found = [for (var i = 0; i < 4; i++) r.nextInt(6)];
  final rest = <int>[
    for (final s in Suit.values)
      for (var k = found[s.index] + 1; k <= 13; k++) cardId(s, k),
  ]..shuffle(r);
  final used = <int>{};
  final cols = <List<int>>[];
  for (var c = 0; c < 7; c++) {
    final col = <int>[];
    final len = r.nextInt(6);
    for (var i = 0; i < len; i++) {
      final options = rest
          .where((id) => !used.contains(id))
          .where((id) => col.isEmpty || stacksOn(id, col.last))
          .toList();
      if (options.isEmpty) break;
      final id = options[r.nextInt(options.length)];
      col.add(id);
      used.add(id);
    }
    cols.add(col);
  }
  final left = rest.where((id) => !used.contains(id)).toList();
  final cut = left.isEmpty ? 0 : r.nextInt(left.length + 1);
  return {
    'stock': left.sublist(0, cut),
    'waste': left.sublist(cut),
    'found': found,
    'cols': cols,
    'down': List<int>.filled(7, 0),
    'moves': 0,
    'undo': <int>[],
  };
}

void main() {
  group('나누기', () {
    test('열 c에 c+1장, 맨 위만 앞면, 덱 24장, 52장 한 번씩', () {
      final e = SolitaireEngine.deal(Random(7));
      for (var c = 0; c < 7; c++) {
        expect(e.column(c).length, c + 1);
        expect(e.faceDownCount(c), c);
      }
      expect(e.stockCards.length, 24);
      expect(e.wasteCards, isEmpty);
      expect(e.moves, 0);
      expect(e.cardsLeft, 52);
      expect(e.canUndo, isFalse);
      expectAllCards(e);
    });

    test('같은 seed 같은 배치, 다른 seed 다른 배치', () {
      expect(
        snap(SolitaireEngine.deal(Random(3))),
        snap(SolitaireEngine.deal(Random(3))),
      );
      expect(
        snap(SolitaireEngine.deal(Random(3))),
        isNot(snap(SolitaireEngine.deal(Random(4)))),
      );
    });

    test('seed 고정 기대값(Fisher–Yates 직접 구현)', () {
      // Random(1)로 직접 섞은 결과를 따로 계산해 맞춘다.
      final r = Random(1);
      final deck = List<int>.generate(52, (i) => i);
      for (var i = 51; i >= 1; i--) {
        final j = r.nextInt(i + 1);
        final t = deck[i];
        deck[i] = deck[j];
        deck[j] = t;
      }
      final e = SolitaireEngine.deal(Random(1));
      expect(e.column(0), [deck[0]]);
      expect(e.column(1), [deck[1], deck[7]]);
      expect(e.column(6).last, deck[27]);
      expect(e.stockCards, deck.sublist(28));
    });
  });

  group('덱', () {
    test('넘기기 → 버림 맨 위, 다시 뒤집으면 같은 순서로 다시 나옴', () {
      final e = SolitaireEngine.deal(Random(2));
      final first = <int>[];
      final order = e.stockCards.reversed.toList();
      for (var i = 0; i < 24; i++) {
        expect(e.drawOrRecycle(), isTrue);
        first.add(e.wasteCards.last);
      }
      expect(first, order);
      expect(e.stockCards, isEmpty);
      expect(e.drawOrRecycle(), isTrue); // 다시 뒤집기
      expect(e.wasteCards, isEmpty);
      expect(e.stockCards.length, 24);
      final second = <int>[];
      for (var i = 0; i < 24; i++) {
        e.drawOrRecycle();
        second.add(e.wasteCards.last);
      }
      expect(second, first);
      expect(e.moves, 49);
    });

    test('덱·버림 모두 비면 false이고 이동 수 그대로', () {
      final e = solitaireFrom(
        cols: ['Kc', '', '', '', '', '', ''],
        found: [13, 13, 13, 12],
        stock: '',
      );
      expect(e.drawOrRecycle(), isFalse);
      expect(e.moves, 0);
    });
  });

  group('놓기 규칙', () {
    test('모으는 곳: 빈 곳엔 그 무늬 A만, 다음은 차례로', () {
      final e = solitaireFrom(cols: ['Ah', '2h', 'As', '3h', '', '', '']);
      expect(e.canMove(col(1), 0, fnd(Suit.heart)), isFalse);
      expect(e.canMove(col(0), 0, fnd(Suit.spade)), isFalse);
      expect(e.move(col(0), 0, fnd(Suit.heart)), isTrue);
      expect(e.canMove(col(3), 0, fnd(Suit.heart)), isFalse);
      expect(e.move(col(1), 0, fnd(Suit.heart)), isTrue);
      expect(e.move(col(3), 0, fnd(Suit.heart)), isTrue);
      expect(e.foundationCount(Suit.heart), 3);
    });

    test('모으는 곳에는 묶음(2장 이상)을 놓을 수 없다', () {
      final e = solitaireFrom(
        cols: ['2s Ah', '', '', '', '', '', ''],
        found: [0, 1, 0, 0],
      );
      expect(e.canMove(col(0), 0, fnd(Suit.spade)), isFalse);
      expect(e.canMove(col(0), 1, fnd(Suit.heart)), isTrue);
    });

    test('열: 색이 다르고 하나 낮아야 한다, 빈 열은 K 묶음만', () {
      final e = solitaireFrom(cols: ['8s', '7h', '7c', '6d', 'Kh', 'Qs', '']);
      expect(e.canMove(col(1), 0, col(0)), isTrue);
      expect(e.canMove(col(2), 0, col(0)), isFalse); // 같은 색
      expect(e.canMove(col(3), 0, col(0)), isFalse); // 두 단계 차이
      expect(e.canMove(col(5), 0, col(6)), isFalse); // 빈 열에 Q
      expect(e.canMove(col(4), 0, col(6)), isTrue); // 빈 열에 K
      expect(e.canMove(col(5), 0, col(4)), isTrue);
    });

    test('묶음 옮기기(중간 앞면 카드부터) + 자동 뒤집기 + 되돌리면 다시 뒷면', () {
      final e = solitaireFrom(
        cols: ['2c 9h 8s 7d', '10c', '', '', '', '', ''],
        down: [1, 0, 0, 0, 0, 0, 0],
      );
      final before = snap(e);
      expect(e.canMove(col(0), 0, col(1)), isFalse); // 뒷면부터는 안 됨
      expect(e.move(col(0), 1, col(1)), isTrue);
      expect(e.column(1), cards('10c 9h 8s 7d'));
      expect(e.column(0), cards('2c'));
      expect(e.faceDownCount(0), 0); // 자동 뒤집기
      expect(e.moves, 1);
      expect(e.undo(), isTrue);
      expect(e.faceDownCount(0), 1);
      expect(snap(e), before);
      expect(e.moves, 1); // undo는 이동 수를 바꾸지 않는다
    });

    test('버림 → 열·모으는 곳, 모으는 곳 → 열(끌기)', () {
      final e = solitaireFrom(
        cols: ['5s', '', '', '', '', '', ''],
        found: [3, 0, 0, 0],
        waste: '10c 4h',
      );
      final h = fnd(Suit.heart);
      expect(e.canMove(_waste, 0, col(0)), isFalse); // 맨 위만
      expect(e.move(_waste, 1, h), isTrue);
      expect(e.foundationCount(Suit.heart), 4);
      expect(e.move(h, 3, col(0)), isTrue); // 4h를 5s 위로
      expect(e.column(0), cards('5s 4h'));
      expect(e.foundationCount(Suit.heart), 3);
      expect(e.canMove(h, 0, col(0)), isFalse); // 맨 위 아님
      expect(e.move(_waste, 0, h), isFalse); // 10c는 하트 자리에 못 감
      expectAllCards(e);
    });

    test('같은 더미·뒷면·덱에서 옮기기는 false', () {
      final e = solitaireFrom(
        cols: ['3d Ks', 'Kh', '', '', '', '', ''],
        down: [1, 0, 0, 0, 0, 0, 0],
        stock: null,
      );
      expect(e.canMove(col(0), 1, col(0)), isFalse);
      expect(e.canMove(col(0), 0, col(2)), isFalse); // 뒷면
      expect(e.canMove(_stock, e.stockCards.length - 1, col(2)), isFalse);
      expect(e.canMove(col(1), 0, _waste), isFalse);
      expect(e.canMove(col(1), 0, _stock), isFalse);
      expect(e.canMove(col(1), 0, 99), isFalse);
      expect(e.canMove(col(1), 5, col(2)), isFalse);
    });
  });

  group('탭 자동 이동', () {
    test('1. 모으는 곳이 먼저', () {
      final e = solitaireFrom(cols: ['2s', 'Ah', '', '', '', '', '']);
      expect(e.autoTarget(col(1), 0), fnd(Suit.heart));
    });

    test('2. 카드 있는 열은 왼쪽부터(출발 열 빼고)', () {
      final e = solitaireFrom(cols: ['9c', '9s', '8h', '', '', '', '']);
      expect(e.autoTarget(col(2), 0), col(0));
    });

    test('3. 빈 열은 마지막, K 묶음만', () {
      final e = solitaireFrom(
        cols: ['5c Kh Qs', '', '', '', '', '', ''],
        down: [1, 0, 0, 0, 0, 0, 0],
      );
      expect(e.autoTarget(col(0), 1), col(1));
      expect(e.autoTarget(col(0), 2), isNull); // Q는 빈 열로 안 감
    });

    test('0번 자리 K는 빈 열로 가지 않는다', () {
      final e = solitaireFrom(cols: ['Kh Qs', '', '', '', '', '', '']);
      expect(e.autoTarget(col(0), 0), isNull);
      expect(e.tap(col(0), 0), isFalse);
    });

    test('버림의 K는 빈 열로 간다', () {
      final e = solitaireFrom(
        cols: ['3c', '', '', '', '', '', ''],
        waste: 'Kd',
      );
      expect(e.autoTarget(_waste, 0), col(1));
    });

    test('대상이 없으면 null, 탭은 false이고 아무것도 안 바뀜', () {
      final e = solitaireFrom(cols: ['3c', '9h', '', '', '', '', '']);
      final before = snap(e);
      expect(e.autoTarget(col(1), 0), isNull);
      expect(e.tap(col(1), 0), isFalse);
      expect(snap(e), before);
      expect(e.moves, 0);
    });

    test('모으는 곳·덱·뒷면은 자동 이동 없음', () {
      final e = solitaireFrom(
        cols: ['3c 2h', '', '', '', '', '', ''],
        down: [1, 0, 0, 0, 0, 0, 0],
        found: [1, 0, 0, 0],
      );
      expect(e.autoTarget(fnd(Suit.heart), 0), isNull);
      expect(e.autoTarget(_stock, 0), isNull);
      expect(e.autoTarget(col(0), 0), isNull);
      expect(e.autoTarget(col(0), 1), fnd(Suit.heart));
    });
  });

  group('되돌리기', () {
    test('덱 넘김·다시 뒤집기·옮기기 왕복 = 처음 상태', () {
      final r = Random(11);
      for (var seed = 0; seed < 30; seed++) {
        final e = SolitaireEngine.deal(Random(seed));
        final start = snap(e);
        var done = 0;
        for (var i = 0; i < 300; i++) {
          if (r.nextInt(3) == 0) {
            if (e.drawOrRecycle()) done++;
          } else if (r.nextInt(6) == 0) {
            // 모으는 곳 → 열(끌기로만 되는 동작)
            final s = Suit.values[r.nextInt(4)];
            final n = e.foundationCount(s);
            if (n > 0 && e.move(fnd(s), n - 1, col(r.nextInt(7)))) done++;
          } else {
            final from = r.nextBool() ? _waste : col(r.nextInt(7));
            final cards = e.pileCards(from);
            if (cards.isEmpty) continue;
            final index = r.nextInt(cards.length);
            if (e.tap(from, index)) done++;
          }
          expectAllCards(e);
        }
        expect(e.undoDepth, done);
        while (e.undo()) {}
        expect(snap(e), start, reason: 'seed $seed');
      }
    });

    test('상한 1000개(가장 오래된 것부터 버림)', () {
      final e = SolitaireEngine.deal(Random(5));
      for (var i = 0; i < 1200; i++) {
        e.drawOrRecycle();
      }
      expect(e.undoDepth, SolitaireEngine.undoLimit);
      expect(e.moves, 1200);
      var n = 0;
      while (e.undo()) {
        n++;
      }
      expect(n, 1000);
      expect(e.canUndo, isFalse);
      expectAllCards(e);
    });
  });

  group('이김·자동 정리', () {
    test('네 모으는 곳이 13이면 이김, 이후 입력 false', () {
      final e = solitaireFrom(
        cols: ['Kc', '', '', '', '', '', ''],
        found: [13, 13, 13, 12],
        stock: '',
      );
      expect(e.isWon, isFalse);
      expect(e.tap(col(0), 0), isTrue);
      expect(e.isWon, isTrue);
      expect(e.cardsLeft, 0);
      expect(e.canUndo, isFalse);
      expect(e.undo(), isFalse);
      expect(e.drawOrRecycle(), isFalse);
      expect(e.canAutoFinish, isFalse);
      expect(e.autoTarget(fnd(Suit.club), 12), isNull);
      expect(e.move(fnd(Suit.club), 12, col(1)), isFalse);
    });

    test('canAutoFinish: 덱에 카드가 있어도 true, 뒷면 하나면 false', () {
      final open = solitaireFrom(cols: ['Kh', '', '', '', '', '', '']);
      expect(open.stockCards, isNotEmpty);
      expect(open.canAutoFinish, isTrue);
      final closed = solitaireFrom(
        cols: ['Kh Qs', '', '', '', '', '', ''],
        down: [1, 0, 0, 0, 0, 0, 0],
      );
      expect(closed.canAutoFinish, isFalse);
      expect(closed.autoFinish(), isEmpty);
    });

    test('autoFinish: 놓은 장수만큼 이동 수, 되돌리기 비움, 이김', () {
      final e = solitaireFrom(cols: ['Kh', '', '', '', '', '', ''], moves: 10);
      e.drawOrRecycle();
      final flown = e.autoFinish();
      expect(e.isWon, isTrue);
      expect(flown.length, 52);
      expect(e.moves, 11 + 52);
      expect(e.canUndo, isFalse);
      expect(e.undoDepth, 0);
      // 무늬마다 A부터 차례로 갔다.
      final per = <Suit, int>{};
      for (final f in flown) {
        final s = suitOf(f.card);
        expect(rankOf(f.card), (per[s] ?? 0) + 1);
        per[s] = rankOf(f.card);
        expect(f.to, fnd(s));
      }
    });

    test('무작위 뒷면 없는 판 200개에서 늘 이긴다', () {
      final r = Random(42);
      for (var i = 0; i < 200; i++) {
        final json = randomOpenBoard(r);
        final e = SolitaireEngine.fromJson(json);
        if (e == null) continue;
        expect(e.canAutoFinish, isTrue);
        final left = e.cardsLeft;
        final flown = e.autoFinish();
        expect(e.isWon, isTrue, reason: '판 $i');
        expect(flown.length, left);
        expect(e.moves, left);
      }
    });
  });

  group('직렬화', () {
    test('왕복(되돌리기 포함)', () {
      final e = SolitaireEngine.deal(Random(9));
      for (var i = 0; i < 40; i++) {
        e.drawOrRecycle();
        e.tap(_waste, e.wasteCards.length - 1);
        for (var c = 0; c < 7; c++) {
          final col0 = e.column(c);
          if (col0.isNotEmpty) e.tap(col(c), e.faceDownCount(c));
        }
      }
      final json = jsonDecode(jsonEncode(e.toJson()));
      final back = SolitaireEngine.fromJson(json)!;
      expect(back.toJson(), e.toJson());
      expect(back.undoDepth, e.undoDepth);
      while (back.undo()) {}
      expect(snap(back), snap(SolitaireEngine.deal(Random(9))));
    });

    Map<String, Object?> good() => solitaireState(
      cols: ['9h 8s', 'Kc', '', '', '', '', ''],
      found: [1, 0, 0, 0],
    );

    final broken = <String, void Function(Map<String, Object?>)>{
      '카드 중복': (m) => (m['stock'] as List)[0] = card('9h'),
      '카드 빠짐': (m) => (m['stock'] as List).removeLast(),
      '53': (m) => (m['stock'] as List).add(52),
      '음수 카드': (m) => (m['stock'] as List)[0] = -1,
      'found 14': (m) => m['found'] = [14, 0, 0, 0],
      'found 3개': (m) => m['found'] = [1, 0, 0],
      'cols 6개': (m) => (m['cols'] as List).removeLast(),
      'down 6개': (m) => m['down'] = [0, 0, 0, 0, 0, 0],
      'down > len': (m) => m['down'] = [3, 0, 0, 0, 0, 0, 0],
      'down 음수': (m) => m['down'] = [-1, 0, 0, 0, 0, 0, 0],
      '맨 위 뒷면': (m) => m['down'] = [2, 0, 0, 0, 0, 0, 0],
      '앞면 묶음 규칙 깨짐': (m) => (m['cols'] as List)[0] = cards('9h 8h'),
      '카드가 글자': (m) =>
          m['stock'] = <Object?>['x', ...(m['stock']! as List).skip(1)],
      'stock 없음': (m) => m.remove('stock'),
    };
    for (final e in broken.entries) {
      test('손상: ${e.key} → null', () {
        final m = good();
        expect(SolitaireEngine.fromJson(m), isNotNull);
        e.value(m);
        expect(SolitaireEngine.fromJson(m), isNull);
      });
    }

    test('손상: state가 배열·null → null, 이긴 판 → null', () {
      expect(SolitaireEngine.fromJson([1, 2]), isNull);
      expect(SolitaireEngine.fromJson(null), isNull);
      expect(
        SolitaireEngine.fromJson(
          solitaireState(found: [13, 13, 13, 13], stock: ''),
        ),
        isNull,
      );
    });

    test('moves가 틀리면 0', () {
      final m = good()..['moves'] = -3;
      expect(SolitaireEngine.fromJson(m)!.moves, 0);
      m['moves'] = 'x';
      expect(SolitaireEngine.fromJson(m)!.moves, 0);
    });

    test('undo만 깨지거나 되돌려 보니 안 맞으면 판은 살고 undo는 빔', () {
      for (final bad in <Object?>[
        'x',
        [1.5],
        [2 | 0 << 2 | 6 << 6 | 1 << 10], // 덱에서 옮김
        [0], // 버림이 비었는데 넘김 되돌리기
        [3],
        [1 << 20],
      ]) {
        final m = good()..['undo'] = bad;
        final e = SolitaireEngine.fromJson(m)!;
        expect(e.canUndo, isFalse, reason: '$bad');
        expect(e.column(0), cards('9h 8s'));
      }
    });

    test('undo 1000개 넘으면 뒤쪽 1000개만', () {
      final e = SolitaireEngine.deal(Random(5));
      for (var i = 0; i < 1000; i++) {
        e.drawOrRecycle();
      }
      final m = e.toJson();
      m['undo'] = [0, 0, ...(m['undo']! as List)];
      // 앞의 [0, 0]은 버려지므로 나머지가 맞으면 산다.
      final back = SolitaireEngine.fromJson(m)!;
      expect(back.undoDepth, 1000);
    });

    test('최악 크기(되돌리기 1000개) < 16KB', () {
      final e = SolitaireEngine.deal(Random(5));
      for (var i = 0; i < 1500; i++) {
        e.drawOrRecycle();
      }
      final m = e.toJson();
      // 가장 큰 코드(옮기기 + 뒤집기 + 13장)로 크기만 잰다.
      m['undo'] = List<int>.filled(
        1000,
        2 | 12 << 2 | 11 << 6 | 13 << 10 | 1 << 15,
      );
      expect(utf8.encode(jsonEncode(m)).length, lessThan(16 * 1024));
    });
  });

  group('이동 수', () {
    test('성공한 옮기기·덱 탭마다 +1, 실패는 그대로', () {
      final e = solitaireFrom(cols: ['9c', '8h', '', '', '', '', '']);
      expect(e.tap(col(1), 0), isTrue);
      expect(e.moves, 1);
      expect(e.tap(col(0), 0), isFalse);
      expect(e.moves, 1);
      e.drawOrRecycle();
      expect(e.moves, 2);
      e.undo();
      expect(e.moves, 2);
    });

    test('2³¹−1에서 멈춘다', () {
      final e = solitaireFrom(
        cols: ['9c', '8h', '', '', '', '', ''],
        moves: SolitaireEngine.maxMoves,
      );
      e.drawOrRecycle();
      expect(e.moves, SolitaireEngine.maxMoves);
    });
  });
}
