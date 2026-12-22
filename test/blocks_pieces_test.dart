import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/blocks/blocks_pieces.dart';

/// 상자 안 칸을 시계 방향으로 한 번 돌린 값(표와 비교용).
Set<(int, int)> _rotateOnce(Iterable<(int, int)> cells, int n) => {
  for (final (x, y) in cells) (n - 1 - y, x),
};

/// 모양을 왼쪽 위로 붙인 것(위치와 무관한 비교용).
Set<(int, int)> _normalize(Iterable<(int, int)> cells) {
  final minX = cells.map((c) => c.$1).reduce(min);
  final minY = cells.map((c) => c.$2).reduce(min);
  return {for (final (x, y) in cells) (x - minX, y - minY)};
}

void main() {
  test('9종이고 칸 수는 3,3,4,4,4,4,5,5,5', () {
    expect(PieceKind.values.length, 9);
    expect(PieceKind.values.map((k) => pieceCellsOf(k, 0).length).toList(), [
      3,
      3,
      4,
      4,
      4,
      4,
      5,
      5,
      5,
    ]);
    for (final k in PieceKind.values) {
      for (var r = 0; r < 4; r++) {
        expect(pieceCellsOf(k, r).length, pieceCellsOf(k, 0).length);
        expect(pieceCellsOf(k, r).toSet().length, pieceCellsOf(k, r).length);
      }
    }
  });

  test('저장 이름', () {
    expect(PieceKind.values.map((k) => k.name), [
      'i3',
      'l3',
      'o',
      't',
      's',
      'l4',
      'plus',
      'u',
      'l5',
    ]);
  });

  test('회전 표는 (x, y) → (N-1-y, x) 규칙과 같고, 네 번 돌리면 제자리', () {
    for (final k in PieceKind.values) {
      final n = pieceBox(k);
      for (var r = 0; r < 4; r++) {
        expect(
          pieceCellsOf(k, r + 1).toSet(),
          _rotateOnce(pieceCellsOf(k, r), n),
          reason: '${k.name} $r',
        );
        for (final (x, y) in pieceCellsOf(k, r)) {
          expect(x, inInclusiveRange(0, n - 1));
          expect(y, inInclusiveRange(0, n - 1));
        }
      }
      var cells = pieceCellsOf(k, 0).toSet();
      for (var i = 0; i < 4; i++) {
        cells = _rotateOnce(cells, n);
      }
      expect(cells, pieceCellsOf(k, 0).toSet());
      expect(pieceCellsOf(k, 4), pieceCellsOf(k, 0));
    }
  });

  test('o와 plus는 돌려도 같고, 나머지는 모양이 바뀐다', () {
    for (final k in PieceKind.values) {
      final same = pieceCellsOf(k, 1).toSet().containsAll(pieceCellsOf(k, 0));
      expect(isSymmetric(k), same, reason: k.name);
    }
    expect(isSymmetric(PieceKind.o), isTrue);
    expect(isSymmetric(PieceKind.plus), isTrue);
  });

  test('상표 거리: 4칸 조각은 4종뿐이고 4칸 일자 막대가 없다', () {
    final fours = PieceKind.values
        .where((k) => pieceCellsOf(k, 0).length == 4)
        .toList();
    expect(fours.length, 4);
    for (final k in PieceKind.values) {
      for (var r = 0; r < 4; r++) {
        final shape = _normalize(pieceCellsOf(k, r));
        expect(shape, isNot({(0, 0), (1, 0), (2, 0), (3, 0)}));
        expect(shape, isNot({(0, 0), (0, 1), (0, 2), (0, 3)}));
      }
    }
  });

  test('나오는 자리는 판 안이고 맨 윗줄이 0행, 가운데', () {
    for (final k in PieceKind.values) {
      final (sx, sy) = spawnOf(k);
      final cells = [for (final (x, y) in pieceCellsOf(k, 0)) (sx + x, sy + y)];
      expect(cells.map((c) => c.$2).reduce(min), 0, reason: k.name);
      for (final (x, y) in cells) {
        expect(x, inInclusiveRange(0, boardCols - 1));
        expect(y, inInclusiveRange(0, boardRows - 1));
      }
      expect(sx, (boardCols - pieceBox(k)) ~/ 2);
    }
  });

  test('벽 차기 순서', () {
    expect(wallKicks, [
      (0, 0),
      (-1, 0),
      (1, 0),
      (-2, 0),
      (2, 0),
      (0, -1),
      (0, 1),
    ]);
  });

  test('가방: 900개를 9개씩 자르면 모두 9종 한 번씩, 같은 seed 같은 순서', () {
    for (final seed in [0, 1, 42]) {
      final bag = PieceBag(Random(seed));
      final order = [for (var i = 0; i < 900; i++) bag.take()];
      for (var i = 0; i < 900; i += 9) {
        expect(order.sublist(i, i + 9).toSet().length, 9);
      }
      final again = PieceBag(Random(seed));
      expect([for (var i = 0; i < 900; i++) again.take()], order);
    }
  });

  test('가방: 남은 것에서 먼저 꺼낸다', () {
    final bag = PieceBag(Random(0), [PieceKind.u, PieceKind.t]);
    expect(bag.remaining, [PieceKind.u, PieceKind.t]);
    expect(bag.take(), PieceKind.u);
    expect(bag.take(), PieceKind.t);
    expect(bag.remaining, isEmpty);
    bag.take();
    expect(bag.remaining.length, 8);
  });
}
