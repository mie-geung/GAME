import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/omok/omok_engine.dart';

import 'support/omok_fixtures.dart';

/// 흑이 [line]을 차례로 두고, 백은 [whites]에 둔다. 흑의 마지막 수로 끝난다.
OmokEngine blackPlays(List<int> line, List<int> whites) {
  final e = OmokEngine();
  for (var k = 0; k < line.length; k++) {
    expect(e.play(line[k]), isTrue);
    if (k < line.length - 1) expect(e.play(whites[k]), isTrue);
  }
  return e;
}

/// 어디에도 줄이 생기지 않는 흩어진 백 자리(가운데 줄 아래쪽).
final List<int> spread = [
  pt(12, 0),
  pt(12, 3),
  pt(12, 6),
  pt(12, 9),
  pt(12, 12),
  pt(10, 1),
  pt(10, 5),
];

void main() {
  group('승리', () {
    final cases = <String, List<int>>{
      '가로(왼쪽 위 끝)': [for (var c = 0; c < 5; c++) pt(0, c)],
      '세로(오른쪽 끝)': [for (var r = 10; r < 15; r++) pt(r, 14)],
      '↘(오른쪽 아래 끝)': [for (var k = 10; k < 15; k++) pt(k - 10, k)],
      '↗(왼쪽 아래 끝)': [for (var k = 0; k < 5; k++) pt(14 - k, k)],
      '가운데 가로': [for (var c = 5; c < 10; c++) pt(7, c)],
    };
    cases.forEach((name, line) {
      test(name, () {
        final e = blackPlays(line, spread);
        expect(e.status, OmokStatus.blackWon);
        expect(e.isOver, isTrue);
        expect(e.winLine, unorderedEquals(line));
      });
    });

    test('가운데 돌로 이어도(마지막 수가 줄 가운데) 이김', () {
      final line = [pt(3, 3), pt(3, 4), pt(3, 6), pt(3, 7), pt(3, 5)];
      final e = blackPlays(line, spread);
      expect(e.status, OmokStatus.blackWon);
      expect(e.winLine, [pt(3, 3), pt(3, 4), pt(3, 5), pt(3, 6), pt(3, 7)]);
    });

    test('여섯 이상(장목)도 이김, winLine은 줄 전체', () {
      final line = [
        for (final c in [0, 1, 2, 4, 5]) pt(5, c),
        pt(5, 3),
      ];
      final e = OmokEngine();
      // 흑 다섯 칸을 먼저 놓으면 그 전에 이길 수 있으니 0,1,2,4,5는 다섯이 아니다.
      for (var k = 0; k < line.length; k++) {
        e.play(line[k]);
        if (k < line.length - 1) e.play(spread[k]);
      }
      expect(e.status, OmokStatus.blackWon);
      expect(e.winLine.length, 6);
    });

    test('넷은 이기지 않는다', () {
      final e = OmokEngine();
      for (var k = 0; k < 4; k++) {
        e.play(pt(7, k));
        e.play(spread[k]);
      }
      expect(e.status, OmokStatus.playing);
      expect(e.winLine, isEmpty);
    });

    test('양쪽이 막힌 다섯도 이김', () {
      final e = position(
        [pt(7, 3), pt(7, 4), pt(7, 5), pt(7, 6)],
        [pt(7, 2), pt(7, 8), pt(0, 0), pt(0, 14)],
      );
      expect(e.play(pt(7, 7)), isTrue);
      expect(e.status, OmokStatus.blackWon);
    });

    test('백도 같은 규칙(백 다섯 → whiteWon)', () {
      final e = position(
        [pt(0, 0), pt(0, 2), pt(0, 4), pt(0, 6), pt(0, 8)],
        [for (var c = 5; c < 9; c++) pt(9, c)],
      );
      expect(e.toPlay, Stone.white);
      expect(e.play(pt(9, 9)), isTrue);
      expect(e.status, OmokStatus.whiteWon);
      expect(e.winLine, [for (var c = 5; c < 10; c++) pt(9, c)]);
    });

    test('여러 방향이 동시에 다섯이면 가로가 먼저', () {
      final e = position(
        [pt(7, 3), pt(7, 4), pt(7, 6), pt(7, 7), pt(3, 5), pt(4, 5)],
        [pt(0, 0), pt(0, 2), pt(0, 4), pt(0, 6), pt(0, 8), pt(14, 14)],
      );
      e.play(pt(5, 5));
      e.play(pt(14, 0));
      e.play(pt(6, 5));
      e.play(pt(14, 2));
      expect(e.play(pt(7, 5)), isTrue);
      expect(e.status, OmokStatus.blackWon);
      expect(e.winLine, [for (var c = 3; c < 8; c++) pt(7, c)]);
    });
  });

  test('무승부: 다섯 없이 225칸을 채우면 draw(마지막은 흑)', () {
    final moves = drawFillMoves();
    expect(moves.length, 225);
    final e = OmokEngine();
    for (var k = 0; k < moves.length; k++) {
      expect(e.play(moves[k]), isTrue, reason: '$k');
      if (k < 224) expect(e.status, OmokStatus.playing);
    }
    expect(e.status, OmokStatus.draw);
    expect(e.winLine, isEmpty);
    expect(e.play(0), isFalse);
  });

  test('차례가 번갈아 바뀌고, 둔 순서·마지막 수', () {
    final e = OmokEngine();
    expect(e.toPlay, Stone.black);
    expect(e.lastMove, isNull);
    e.play(112);
    expect(e.at(112), Stone.black);
    expect(e.toPlay, Stone.white);
    e.play(113);
    expect(e.at(113), Stone.white);
    expect(e.moves, [112, 113]);
    expect(e.lastMove, 113);
    expect(e.toPlay, Stone.black);
  });

  test('빈칸 아님·범위 밖·끝난 판은 false', () {
    final e = OmokEngine()..play(112);
    expect(e.play(112), isFalse);
    expect(e.play(-1), isFalse);
    expect(e.play(225), isFalse);
    expect(e.moves, [112]);
    final won = blackPlays([for (var c = 0; c < 5; c++) pt(0, c)], spread);
    expect(won.play(pt(14, 14)), isFalse);
    expect(won.undoPair(), isFalse);
    expect(won.canUndoPair, isFalse);
  });

  test('undoPair: 내 차례에 두 수를 빼고, 조건이 아니면 false', () {
    final e = OmokEngine();
    expect(e.canUndoPair, isFalse);
    e.play(112);
    expect(e.canUndoPair, isFalse); // 컴퓨터 차례
    expect(e.undoPair(), isFalse);
    e.play(113);
    expect(e.canUndoPair, isTrue);
    e.play(127);
    expect(e.canUndoPair, isFalse); // 컴퓨터 차례(홀수)
    e.play(128);
    expect(e.undoPair(), isTrue);
    expect(e.moves, [112, 113]);
    expect(e.at(127), Stone.none);
    expect(e.at(128), Stone.none);
    expect(e.toPlay, Stone.black);
    expect(e.undoPair(), isTrue);
    expect(e.moves, isEmpty);
    expect(e.undoPair(), isFalse);
  });

  test('copy는 따로 움직인다', () {
    final e = OmokEngine()..play(112);
    final c = e.copy()..play(113);
    expect(e.moves, [112]);
    expect(c.moves, [112, 113]);
    expect(e.at(113), Stone.none);
  });

  group('직렬화', () {
    test('왕복', () {
      final e = position([112, 98, 126], [113, 127]);
      final back = OmokEngine.fromJson(e.toJson())!;
      expect(back.moves, e.moves);
      for (var i = 0; i < 225; i++) {
        expect(back.at(i), e.at(i));
      }
      expect(back.toPlay, Stone.white); // 홀수 길이 허용(컴퓨터 차례)
      expect(OmokEngine.fromJson({'moves': <int>[]})!.moves, isEmpty);
    });

    test('손상된 값은 null', () {
      final five = [
        ...interleave([
          for (var c = 0; c < 5; c++) pt(0, c),
        ], spread.take(4).toList()),
      ];
      final bad = <Object?>[
        null,
        [1, 2],
        'moves',
        {'moves': 'x'},
        {'moves': null},
        {'v': 1},
        {
          'moves': [1, 1],
        },
        {
          'moves': [-1],
        },
        {
          'moves': [225],
        },
        {
          'moves': [1.5],
        },
        {
          'moves': ['1'],
        },
        {'moves': five},
        {
          'moves': [...five, 200],
        },
        {'moves': drawFillMoves()},
        {'moves': List.generate(226, (i) => i % 225)},
      ];
      for (final b in bad) {
        expect(OmokEngine.fromJson(b), isNull, reason: '$b');
      }
    });

    test('224수(꽉 차기 바로 전)는 살아난다', () {
      final moves = drawFillMoves().take(224).toList();
      final e = OmokEngine.fromJson({'moves': moves})!;
      expect(e.status, OmokStatus.playing);
      expect(e.toPlay, Stone.black);
    });
  });
}
