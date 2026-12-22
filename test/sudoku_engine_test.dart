import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';

import 'support/sudoku_fixtures.dart';

/// 알려진 퍼즐에서 처음 빈칸들.
final List<int> blanks = [
  for (var i = 0; i < 81; i++)
    if (knownPuzzle[i] == '0') i,
];

int answer(int i) => int.parse(knownSolution[i]);

/// 해답과 다른 숫자 하나.
int wrong(int i) => answer(i) % 9 + 1;

void main() {
  late SudokuEngine e;
  setUp(() => e = SudokuEngine(knownSudoku()));

  group('기본', () {
    test('첫 선택은 첫 빈칸, 빈칸 수', () {
      expect(e.selected, 2);
      expect(e.emptyCount, 51);
      expect(e.isSolved, isFalse);
      expect(e.canUndo, isFalse);
      expect(e.canErase, isFalse);
    });

    test('select는 0~80만', () {
      e.select(80);
      expect(e.selected, 80);
      e.select(81);
      e.select(-1);
      expect(e.selected, 80);
    });

    test('peers는 칸마다 20개, 자기 자신 없음', () {
      for (var i = 0; i < 81; i++) {
        expect(sudokuPeers[i].length, 20);
        expect(sudokuPeers[i].contains(i), isFalse);
      }
      expect(boxOf(0), 0);
      expect(boxOf(80), 8);
      expect(boxOf(40), 4);
    });

    test('SudokuPuzzle은 81칸이 아니면 거부', () {
      expect(
        () => SudokuPuzzle(givens: [0], solution: digitsOf(knownSolution)),
        throwsArgumentError,
      );
    });
  });

  group('입력', () {
    test('처음 숫자 칸에는 넣거나 지울 수 없다', () {
      e.select(0); // 5
      expect(e.input(3), isFalse);
      expect(e.erase(), isFalse);
      expect(e.canErase, isFalse);
      expect(e.valueAt(0), 5);
      e.toggleNotesMode();
      expect(e.input(3), isFalse);
      expect(e.notesAt(0), 0);
    });

    test('숫자 넣기, 같은 숫자 다시 = 지움', () {
      e.select(2);
      expect(e.input(4), isTrue);
      expect(e.valueAt(2), 4);
      expect(e.isWrong(2), isFalse);
      expect(e.emptyCount, 50);
      expect(e.input(4), isTrue);
      expect(e.valueAt(2), 0);
      expect(e.input(0), isFalse);
      expect(e.input(10), isFalse);
    });

    test('틀린 숫자는 isWrong(처음 숫자는 아님)', () {
      e.select(2);
      e.input(wrong(2));
      expect(e.isWrong(2), isTrue);
      expect(e.isWrong(0), isFalse);
      expect(e.isWrong(3), isFalse); // 빈칸
    });

    test('메모 토글, 값 있는 칸은 메모 무시', () {
      e.toggleNotesMode();
      expect(e.notesMode, isTrue);
      e.select(2);
      e.input(1);
      e.input(4);
      expect(e.notesAt(2), 1 | 8);
      e.input(1);
      expect(e.notesAt(2), 8);
      e.toggleNotesMode();
      e.input(4);
      e.toggleNotesMode();
      expect(e.input(7), isFalse);
      expect(e.notesAt(2), 0, reason: '값을 넣으면 그 칸 메모는 0');
    });

    test('값을 넣으면 같은 줄·열·상자 20칸의 그 메모가 지워지고, 한 번에 되돌린다', () {
      e.toggleNotesMode();
      // 같은 줄(0행) 칸 3, 같은 열(2열) 칸 29, 같은 상자 칸 18, 관계없는 칸 40
      for (final i in [3, 29, 18, 40]) {
        e.select(i);
        e.input(4);
        e.input(2);
      }
      e.toggleNotesMode();
      e.select(2);
      final depth = e.undoDepth;
      e.input(4);
      expect(e.undoDepth, depth + 1);
      for (final i in [3, 29, 18]) {
        expect(e.notesAt(i), 2, reason: '칸 $i');
      }
      expect(e.notesAt(40), 2 | 8);
      e.select(60);
      expect(e.undo(), isTrue);
      expect(e.valueAt(2), 0);
      for (final i in [3, 29, 18, 40]) {
        expect(e.notesAt(i), 2 | 8, reason: '칸 $i');
      }
      expect(e.selected, 2, reason: '되돌린 칸을 선택');
    });

    test('지우기: 값이 먼저, 그다음 메모', () {
      e.select(2);
      e.toggleNotesMode();
      e.input(1);
      e.toggleNotesMode();
      e.input(4); // 메모는 0이 된다
      expect(e.canErase, isTrue);
      e.erase();
      expect(e.valueAt(2), 0);
      expect(e.canErase, isFalse);
      e.toggleNotesMode();
      e.input(6);
      expect(e.canErase, isTrue);
      e.erase();
      expect(e.notesAt(2), 0);
      expect(e.erase(), isFalse);
    });

    test('선택·메모 모드 변경은 되돌리기 단위가 아니다', () {
      e.select(5);
      e.toggleNotesMode();
      expect(e.canUndo, isFalse);
    });

    test('되돌리기 스택은 200개까지', () {
      e.select(2);
      for (var k = 0; k < 250; k++) {
        e.input(k.isEven ? 1 : 2);
      }
      expect(e.undoDepth, maxUndo);
      var n = 0;
      while (e.undo()) {
        n++;
      }
      expect(n, maxUndo);
      // 가장 오래된 50개는 버려져 첫 상태(빈칸)로 돌아가지 않는다.
      expect(e.valueAt(2), isNot(0));
    });

    test('isDigitDone: 맞는 숫자 9개면 true, 그 숫자 넣기 무시', () {
      // 9를 모두 채운다.
      for (final i in blanks.where((i) => answer(i) == 9)) {
        e.select(i);
        e.input(9);
      }
      expect(e.isDigitDone(9), isTrue);
      expect(e.isDigitDone(1), isFalse);
      final other = blanks.firstWhere((i) => answer(i) != 9);
      e.select(other);
      expect(e.input(9), isFalse);
      expect(e.valueAt(other), 0);
    });

    test('틀린 숫자는 다 쓴 수에 들어가지 않는다', () {
      final nines = blanks.where((i) => answer(i) == 9).toList();
      for (final i in nines.skip(1)) {
        e.select(i);
        e.input(9);
      }
      final other = blanks.firstWhere((i) => answer(i) != 9);
      e.select(other);
      e.input(9); // 틀린 9
      expect(e.isDigitDone(9), isFalse);
    });

    test('마지막 칸을 맞게 넣으면 isSolved, 이후 입력·지우기·되돌리기 무시', () {
      e = SudokuEngine(almostSolved(blanks: 2));
      final first = e.selected;
      e.input(answer(first));
      expect(e.isSolved, isFalse);
      final second = blanks[1];
      e.select(second);
      e.input(wrong(second));
      expect(e.isSolved, isFalse);
      e.input(answer(second));
      expect(e.isSolved, isTrue);
      expect(e.emptyCount, 0);
      expect(e.canUndo, isFalse);
      expect(e.undo(), isFalse);
      expect(e.input(1), isFalse);
      expect(e.erase(), isFalse);
    });
  });

  group('저장', () {
    Map<String, Object?> played() {
      e = SudokuEngine(knownSudoku());
      e.select(2);
      e.input(4);
      e.select(3);
      e.toggleNotesMode();
      e.input(6);
      e.input(2);
      e.select(5);
      return e.toJson();
    }

    Map<String, Object?> roundTrip(Map<String, Object?> j) =>
        jsonDecode(jsonEncode(j)) as Map<String, Object?>;

    test('왕복하면 같다(되돌리기 포함)', () {
      final json = roundTrip(played());
      final back = SudokuEngine.fromJson(json)!;
      expect(back.toJson(), json);
      expect(back.selected, 5);
      expect(back.notesMode, isTrue);
      expect(back.valueAt(2), 4);
      expect(back.notesAt(3), 32 | 2);
      expect(back.undoDepth, 3);
      expect(back.undo(), isTrue);
      expect(back.notesAt(3), 32);
      expect(json['givens'], knownPuzzle);
      expect(json['solution'], knownSolution);
    });

    Map<String, Object?> base() => roundTrip(played());

    void expectNull(void Function(Map<String, Object?> j) change, String why) {
      final j = base();
      change(j);
      expect(SudokuEngine.fromJson(j), isNull, reason: why);
    }

    test('손상된 판은 null', () {
      expect(SudokuEngine.fromJson(null), isNull);
      expect(SudokuEngine.fromJson([1, 2]), isNull);
      expect(SudokuEngine.fromJson('x'), isNull);
      expectNull((j) => j['givens'] = knownPuzzle.substring(1), '길이 80');
      expectNull((j) => j['values'] = '${knownPuzzle}0', '길이 82');
      expectNull(
        (j) => j['values'] = 'a${(j['values'] as String).substring(1)}',
        '글자 섞임',
      );
      expectNull((j) => j['solution'] = '1' * 81, '올바르지 않은 해답');
      expectNull((j) => j['solution'] = 5, '해답이 숫자');
      expectNull((j) {
        final g = (j['givens'] as String).split('');
        g[2] = '1'; // 해답은 4
        j['givens'] = g.join();
      }, 'givens ≠ solution');
      expectNull((j) {
        final v = (j['values'] as String).split('');
        v[0] = '1'; // 처음 숫자 5 칸
        j['values'] = v.join();
      }, 'values가 처음 숫자를 바꿈');
      expectNull((j) => (j['notes'] as List)[0] = 512, 'notes 512');
      expectNull((j) => (j['notes'] as List)[0] = -1, 'notes 음수');
      expectNull((j) => (j['notes'] as List)[0] = 1.5, 'notes 실수');
      expectNull((j) => (j['notes'] as List).removeLast(), 'notes 개수');
      expectNull((j) => j['notes'] = 'x', 'notes 형');
      expectNull((j) => j.remove('values'), 'values 없음');
      expectNull((j) => j['values'] = knownSolution, '다 맞은 판');
    });

    test('되돌리기만 깨지면 판은 살고 되돌리기는 빈다', () {
      for (final bad in <Object?>[
        'x',
        [
          [1, 2],
        ],
        [
          [0, 0, 0], // 처음 숫자 칸
        ],
        [
          [81, 0, 0],
        ],
        [
          [2, 10, 0],
        ],
        [
          [2, 0, 512],
        ],
        [<int>[]],
        [
          [
            for (var k = 0; k < 22; k++) ...[2, 0, 0],
          ],
        ],
      ]) {
        final j = base()..['undo'] = bad;
        final back = SudokuEngine.fromJson(j);
        expect(back, isNotNull, reason: '$bad');
        expect(back!.undoDepth, 0, reason: '$bad');
        expect(back.valueAt(2), 4);
      }
    });

    test('되돌리기가 200개보다 많으면 최근 200개만', () {
      final j = base()
        ..['undo'] = [
          for (var k = 0; k < 230; k++) [2, 0, 0],
        ];
      expect(SudokuEngine.fromJson(j)!.undoDepth, maxUndo);
    });

    test('selected 범위 밖·형 틀림 → 첫 빈칸, notesMode 형 틀림 → false', () {
      for (final s in <Object?>[81, -1, '3', null, 2.5]) {
        final j = base()
          ..['selected'] = s
          ..['notesMode'] = 'yes';
        final back = SudokuEngine.fromJson(j)!;
        expect(back.selected, 3, reason: '$s'); // 칸 2는 값이 있다
        expect(back.notesMode, isFalse);
      }
    });

    test('값 있는 칸의 메모는 0으로 바로잡는다', () {
      final j = base();
      (j['notes'] as List)[2] = 7;
      expect(SudokuEngine.fromJson(j)!.notesAt(2), 0);
    });

    test('최악 크기(200단위 × 21칸) JSON < 64KB', () {
      final j = base();
      j['notes'] = List<int>.filled(81, allNotes);
      j['undo'] = [
        for (var u = 0; u < maxUndo; u++)
          [
            for (var k = 0; k < 21; k++) ...[80, 9, allNotes],
          ],
      ];
      final size = utf8.encode(jsonEncode(j)).length;
      expect(size, lessThan(64 * 1024));
    });

    test('실제로 21칸을 바꾸는 입력 200번도 64KB 안', () {
      // 메모를 가득 채운 뒤 숫자를 넣고 지우기를 반복한다.
      e.toggleNotesMode();
      for (var i = 0; i < 81; i++) {
        if (e.isGiven(i)) continue;
        e.select(i);
        for (var d = 1; d <= 9; d++) {
          e.input(d);
        }
      }
      e.toggleNotesMode();
      for (var k = 0; k < 300; k++) {
        e.select(blanks[k % blanks.length]);
        e.input(1 + k % 9);
      }
      final size = utf8.encode(jsonEncode(e.toJson())).length;
      expect(size, lessThan(64 * 1024));
      expect(e.undoDepth, maxUndo);
    });
  });
}
