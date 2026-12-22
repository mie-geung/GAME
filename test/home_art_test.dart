import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/screens/home_art.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final size in [220.0, 120.0, 80.0, 0.0]) {
    testWidgets('게임 6개 그림이 $size 크기에서 예외 없이 그려진다', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: Wrap(
              children: [
                for (final id in GameId.values)
                  HomeArt(key: ValueKey(id), id: id, size: size),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final id in GameId.values) {
        final art = find.byKey(ValueKey(id));
        expect(tester.getSize(art), Size.square(size));
        expect(
          find.descendant(of: art, matching: find.byType(CustomPaint)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: art, matching: find.byType(ExcludeSemantics)),
          findsOneWidget,
        );
      }
      // 그림은 화면 읽기에 보이지 않는다(글자 노드 없음).
      expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
      handle.dispose();
    });
  }

  test('shouldRepaint는 게임이 다를 때만', () {
    const a = HomeArtPainter(GameId.sudoku);
    expect(a.shouldRepaint(const HomeArtPainter(GameId.sudoku)), isFalse);
    expect(a.shouldRepaint(const HomeArtPainter(GameId.omok)), isTrue);
  });

  testWidgets('그림은 글자 크기 설정과 상관없이 같은 크기', (tester) async {
    for (final scale in [1.0, 2.0]) {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Center(child: HomeArt(id: GameId.sudoku, size: 220)),
          ),
        ),
      );
      expect(tester.getSize(find.byType(HomeArt)), const Size.square(220));
      expect(tester.takeException(), isNull);
    }
  });
}
