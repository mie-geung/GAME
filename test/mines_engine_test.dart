import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/games/mines/mines_engine.dart';

import 'support/mines_fixtures.dart';

void main() {
  group('설정', () {
    test('쉬움 9×9/10, 보통 12×12/24, 어려움 14×14/36', () {
      MinesConfig c(Difficulty d) => MinesConfig.of(d);
      expect([c(Difficulty.easy).rows, c(Difficulty.easy).cols], [9, 9]);
      expect(c(Difficulty.easy).mines, 10);
      expect([c(Difficulty.normal).rows, c(Difficulty.normal).cols], [12, 12]);
      expect(c(Difficulty.normal).mines, 24);
      expect([c(Difficulty.hard).rows, c(Difficulty.hard).cols], [14, 14]);
      expect(c(Difficulty.hard).mines, 36);
      final e = MinesEngine(Difficulty.hard, random: Random(0));
      expect(e.cellCount, 196);
      expect(e.mineCount, 36);
      expect(e.started, isFalse);
      expect(e.status, MinesStatus.playing);
    });
  });

  group('첫 열기', () {
    for (final d in Difficulty.values) {
      test('${d.name}: 구석·가장자리·가운데 × seed 0~49 모두 안전', () {
        final c = MinesConfig.of(d);
        final spots = [
          0,
          c.cols - 1,
          c.rows * c.cols - 1,
          c.cols ~/ 2, // 위 가장자리
          (c.rows ~/ 2) * c.cols, // 왼쪽 가장자리
          (c.rows ~/ 2) * c.cols + c.cols ~/ 2, // 가운데
        ];
        for (final p in spots) {
          for (var seed = 0; seed < 50; seed++) {
            final e = MinesEngine(d, random: Random(seed));
            expect(e.open(p), isTrue);
            expect(e.started, isTrue);
            expect(e.status, isNot(MinesStatus.lost));
            expect(e.isMine(p), isFalse);
            for (final n in e.neighbors(p)) {
              expect(e.isMine(n), isFalse, reason: 'seed $seed p $p n $n');
            }
            final total = [
              for (var i = 0; i < e.cellCount; i++)
                if (e.isMine(i)) i,
            ].length;
            expect(total, c.mines);
            // 둘레에 지뢰가 없으니 첫 칸은 0 → 퍼진다.
            expect(e.adjacent(p), 0);
            expect(e.openedSafe, greaterThan(1));
          }
        }
      });
    }

    test('같은 seed = 같은 판, 다른 seed = 다른 판', () {
      Map<String, Object?> board(int seed) {
        final e = MinesEngine(Difficulty.normal, random: Random(seed));
        e.open(70);
        return e.toJson();
      }

      expect(board(7), board(7));
      expect(board(7)['mines'], isNot(board(8)['mines']));
    });

    test('첫 열기 전: isMine은 늘 false, 깃발은 꽂을 수 있다', () {
      final e = MinesEngine(Difficulty.easy, random: Random(1));
      for (var i = 0; i < e.cellCount; i++) {
        expect(e.isMine(i), isFalse);
        expect(e.adjacent(i), 0);
      }
      expect(e.toggleFlag(3), isTrue);
      expect(e.isFlagged(3), isTrue);
      expect(e.flagCount, 1);
      expect(e.minesLeft, 9);
      expect(e.started, isFalse);
    });

    test('첫 칸 둘레의 깃발은 배치에 영향이 없고, 퍼지기로 열리지 않는다', () {
      for (var seed = 0; seed < 20; seed++) {
        final e = MinesEngine(Difficulty.easy, random: Random(seed));
        e.toggleFlag(41); // 40의 오른쪽
        e.open(40);
        expect(e.isMine(41), isFalse);
        expect(e.isFlagged(41), isTrue);
        expect(e.isOpen(41), isFalse);
      }
    });

    test('깃발 칸·범위 밖은 열리지 않는다', () {
      final e = MinesEngine(Difficulty.easy, random: Random(1));
      e.toggleFlag(5);
      expect(e.open(5), isFalse);
      expect(e.open(-1), isFalse);
      expect(e.open(81), isFalse);
      expect(e.started, isFalse);
    });
  });

  group('퍼지기·숫자', () {
    test('0 영역과 경계 숫자를 열고, 깃발 칸은 열지 않는다', () {
      final mines = easyTopMines;
      final e = minesFrom(
        minesState(Difficulty.easy, mines: mines, open: {80}, flags: {72}),
        Difficulty.easy,
      );
      expect(e.open(40), isTrue);
      expect(e.status, MinesStatus.playing);
      expect(e.isOpen(72), isFalse);
      expect(e.isFlagged(72), isTrue);
      // 둘째 줄 1~8열(경계 숫자)은 열린다.
      for (var c = 1; c < 9; c++) {
        expect(e.isOpen(9 + c), isTrue, reason: 'col $c');
      }
      // 숫자: (1,1)은 0,1,2,9 → 4. (1,4)는 3,4,5 → 3. (2,0)은 9 → 1. (2,1)은 9 → 1.
      expect(e.adjacent(10), 4);
      expect(e.adjacent(13), 3);
      expect(e.adjacent(18), 1);
      expect(e.adjacent(19), 1);
      expect(e.adjacent(40), 0);
      expect(e.openedSafe, 70);
    });

    test('큰 빈 판(14×14)에서 재귀 없이 끝나고 중복 없이 연다 → 이김', () {
      // 지뢰 36개: 0~1줄 28개 + 2줄 앞 8개.
      final mines = {for (var i = 0; i < 36; i++) i};
      final e = minesFrom(
        minesState(Difficulty.hard, mines: mines, open: {195}),
        Difficulty.hard,
      );
      expect(e.open(150), isTrue);
      expect(e.openedSafe, 196 - 36);
      expect(e.status, MinesStatus.won);
      expect(e.minesLeft, 0);
      for (final m in mines) {
        expect(e.isFlagged(m), isTrue);
      }
    });
  });

  group('코드(chord)', () {
    final mines = easyTopMines;

    test('깃발 수가 숫자와 같으면 나머지를 연다 → 마지막 칸이면 이김', () {
      final e = minesFrom(
        minesState(
          Difficulty.easy,
          mines: mines,
          open: easyOpenAllBut(mines, {11}),
          flags: {0, 1, 2, 9},
        ),
        Difficulty.easy,
      );
      expect(e.adjacent(10), 4);
      expect(e.chord(10), isTrue);
      expect(e.isOpen(11), isTrue);
      expect(e.status, MinesStatus.won);
      expect(e.minesLeft, 0);
    });

    test('깃발 수가 다르면 아무것도 안 한다', () {
      final e = minesFrom(
        minesState(
          Difficulty.easy,
          mines: mines,
          open: easyOpenAllBut(mines, {11}),
          flags: {0, 1},
        ),
        Difficulty.easy,
      );
      final before = e.toJson();
      expect(e.chord(10), isFalse);
      expect(e.toJson(), before);
    });

    test('틀린 깃발이면 짐 + 이번에 연 지뢰 모두 exploded', () {
      final e = minesFrom(
        minesState(
          Difficulty.easy,
          mines: mines,
          open: easyOpenAllBut(mines, {11, 18, 19, 20}),
          flags: {11, 18, 19, 20},
        ),
        Difficulty.easy,
      );
      expect(e.chord(10), isTrue);
      expect(e.status, MinesStatus.lost);
      for (final m in [0, 1, 2, 9]) {
        expect(e.isExploded(m), isTrue, reason: '$m');
      }
      expect(e.isExploded(3), isFalse);
      for (final f in [11, 18, 19, 20]) {
        expect(e.isWrongFlag(f), isTrue);
      }
    });

    test('숫자 아닌 칸(닫힌 칸·0 칸)은 무시', () {
      final e = minesFrom(
        minesState(Difficulty.easy, mines: mines, open: {80}),
        Difficulty.easy,
      );
      expect(e.chord(80), isFalse); // 0 칸
      expect(e.chord(40), isFalse); // 닫힌 칸
    });
  });

  group('깃발', () {
    test('열린 칸은 무시, 깃발 수 제한 없음(minesLeft 음수)', () {
      final e = minesFrom(
        minesState(Difficulty.easy, mines: easyTopMines, open: {80}),
        Difficulty.easy,
      );
      expect(e.toggleFlag(80), isFalse);
      for (var i = 20; i < 31; i++) {
        expect(e.toggleFlag(i), isTrue);
      }
      expect(e.flagCount, 11);
      expect(e.minesLeft, -1);
      expect(e.toggleFlag(20), isTrue);
      expect(e.isFlagged(20), isFalse);
      expect(e.minesLeft, 0);
    });
  });

  group('승패', () {
    test('마지막 안전 칸을 열면 이김, 남은 지뢰에 깃발이 모두 꽂힌다', () {
      final mines = easyTopMines;
      final e = minesFrom(
        minesState(
          Difficulty.easy,
          mines: mines,
          open: easyOpenAllBut(mines, {44}),
          flags: {0},
        ),
        Difficulty.easy,
      );
      expect(e.open(44), isTrue);
      expect(e.status, MinesStatus.won);
      expect(e.minesLeft, 0);
      expect(e.flagCount, 10);
    });

    test('지뢰를 밟으면 짐: exploded·isMine·틀린 깃발, 맞는 깃발은 그대로', () {
      final mines = easyTopMines;
      final e = minesFrom(
        minesState(Difficulty.easy, mines: mines, open: {80}, flags: {1, 40}),
        Difficulty.easy,
      );
      expect(e.open(0), isTrue);
      expect(e.status, MinesStatus.lost);
      expect(e.isOver, isTrue);
      expect(e.isExploded(0), isTrue);
      expect(e.isExploded(2), isFalse);
      expect(e.isMine(2), isTrue);
      expect(e.isFlagged(1), isTrue);
      expect(e.isWrongFlag(1), isFalse);
      expect(e.isWrongFlag(40), isTrue);
    });

    test('끝난 판에서는 모든 입력이 false이고 상태가 안 바뀐다', () {
      final e = minesFrom(
        minesState(Difficulty.easy, mines: easyTopMines, open: {80}),
        Difficulty.easy,
      );
      e.open(0);
      final before = e.toJson();
      expect(e.open(50), isFalse);
      expect(e.toggleFlag(50), isFalse);
      expect(e.chord(80), isFalse);
      expect(e.toJson(), before);
    });
  });

  group('직렬화', () {
    test('왕복: 열린 칸·깃발·모드·지뢰', () {
      final e = MinesEngine(Difficulty.normal, random: Random(3));
      e.open(70);
      final closed = [
        for (var i = 0; i < e.cellCount; i++)
          if (!e.isOpen(i)) i,
      ];
      e.toggleFlag(closed.first);
      e.setFlagMode(true);
      final json = e.toJson();
      final back = MinesEngine.fromJson(
        jsonDecode(jsonEncode(json)),
        difficulty: Difficulty.normal,
        random: Random(0),
      )!;
      expect(back.toJson(), json);
      expect(back.flagMode, isTrue);
      expect(back.started, isTrue);
      expect(back.minesLeft, e.minesLeft);
      expect(back.openedSafe, e.openedSafe);
      for (var i = 0; i < e.cellCount; i++) {
        expect(back.adjacent(i), e.adjacent(i));
      }
    });

    test('크기 < 1KB(어려움)', () {
      final e = MinesEngine(Difficulty.hard, random: Random(3));
      e.open(100);
      expect(jsonEncode(e.toJson()).length, lessThan(1024));
    });

    final good = minesState(Difficulty.easy, mines: easyTopMines, open: {80});
    Map<String, Object?> bad(Map<String, Object?> patch) => {...good, ...patch};
    final cases = <String, Object?>{
      '길이 틀림': bad({'cells': (good['cells'] as String).substring(1)}),
      '지뢰 길이 틀림': bad({'mines': '${good['mines']}0'}),
      '모르는 글자': bad({
        'cells': (good['cells'] as String).replaceFirst('c', 'x'),
      }),
      '지뢰 글자 이상': bad({
        'mines': (good['mines'] as String).replaceFirst('0', '2'),
      }),
      '지뢰 수 틀림': bad({
        'mines': (good['mines'] as String).replaceFirst('0', '1'),
      }),
      '열린 지뢰': minesState(Difficulty.easy, mines: easyTopMines, open: {80, 0}),
      '열린 칸 0개': minesState(Difficulty.easy, mines: easyTopMines),
      '이긴 판': minesState(
        Difficulty.easy,
        mines: easyTopMines,
        open: easyOpenAllBut(easyTopMines, {}),
      ),
      'rows가 난이도와 다름': bad({'rows': 12}),
      'count가 다름': bad({'count': 11}),
      '배열 state': [1, 2, 3],
      'null': null,
      '글자가 숫자': bad({'cells': 42}),
    };
    cases.forEach((name, state) {
      test('손상 → null: $name', () {
        expect(
          MinesEngine.fromJson(
            state,
            difficulty: Difficulty.easy,
            random: Random(0),
          ),
          isNull,
        );
      });
    });

    test('다른 난이도로 읽으면 null', () {
      expect(
        MinesEngine.fromJson(
          good,
          difficulty: Difficulty.normal,
          random: Random(0),
        ),
        isNull,
      );
    });

    test('flagMode 이상값 → false', () {
      for (final v in [null, 1, 'true', <int>[]]) {
        final e = minesFrom(
          minesState(
            Difficulty.easy,
            mines: easyTopMines,
            open: {80},
            flagMode: v,
          ),
          Difficulty.easy,
        );
        expect(e.flagMode, isFalse);
      }
    });
  });
}
