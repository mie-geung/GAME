import 'package:flutter_test/flutter_test.dart';

import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/theme/game_colors.dart';
import 'package:game/src/widgets/tool_button.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_game.dart';
import 'support/harness.dart';

/// 글자 크기 1.3배에서 넘침(overflow)이 없는지, 아이콘 버튼에 라벨이 있는지 본다.
/// 넘치면 Flutter가 예외를 내서 테스트가 실패한다.
void main() {
  for (final locale in const [Locale('ko'), Locale('en')]) {
    final ko = locale.languageCode == 'ko';
    String t(String k, String e) => ko ? k : e;

    group('글자 1.3배 (${locale.languageCode})', () {
      testWidgets('홈(이어 하기 카드 포함)', (tester) async {
        await pumpGameApp(
          tester,
          storage: MemoryStorage({
            'save.sudoku': saveJson('sudoku', difficulty: 'normal'),
          }),
          games: FakeGames().both,
          locale: locale,
          textScale: 1.3,
        );
        expect(tester.takeException(), isNull);
        expect(find.byTooltip(t('기록과 설정', 'Records & settings')), findsOne);
      });

      testWidgets('기록과 설정', (tester) async {
        await pumpGameApp(
          tester,
          storage: MemoryStorage(),
          games: FakeGames().both,
          locale: locale,
          textScale: 1.3,
        );
        await tester.tap(find.byTooltip(t('기록과 설정', 'Records & settings')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byTooltip(t('뒤로', 'Back')), findsOne);
      });

      testWidgets('05 → 게임 틀 → 03 → 04 → 06', (tester) async {
        await pumpGameApp(
          tester,
          storage: MemoryStorage(),
          games: FakeGames().both,
          locale: locale,
          textScale: 1.3,
        );
        await tester.tap(find.byKey(const ValueKey('game-sudoku')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // 05
        await tester.tap(find.text(t('시작하기', 'Start')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // 게임 틀
        for (final label in [
          t('뒤로', 'Back'),
          t('규칙 보기', 'Rules'),
          t('멈춤', 'Pause'),
        ]) {
          expect(find.byTooltip(label), findsOne, reason: label);
        }

        await tester.tap(find.byTooltip(t('규칙 보기', 'Rules')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // 03
        await tester.tap(find.text(t('알겠어요', 'Got it')));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip(t('멈춤', 'Pause')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // 04
        await tester.tap(find.text(t('계속하기', 'Continue')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('fake-win')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull); // 06
        expect(find.text(t('최고 기록', 'New best')), findsOne);
        await unmount(tester);
      });
    });
  }

  testWidgets('홈 목록 줄은 한 번에 읽힌다', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpGameApp(
      tester,
      storage: MemoryStorage(),
      games: FakeGames().both,
    );
    expect(
      find.bySemanticsLabel(RegExp('^스도쿠\n숫자 1~9로 칸을 채워요')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('이어 하기 카드는 버튼 하나로 읽힌다', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpGameApp(
      tester,
      storage: MemoryStorage({
        'save.sudoku': saveJson('sudoku', difficulty: 'normal'),
      }),
      games: FakeGames().both,
    );
    expect(find.bySemanticsLabel('스도쿠 · 보통 이어 하기'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('이어 하기 카드는 화면 읽기의 누르기 동작으로 열린다', (tester) async {
    final handle = tester.ensureSemantics();
    final fakes = FakeGames();
    await pumpGameApp(
      tester,
      storage: MemoryStorage({
        'save.sudoku': saveJson('sudoku', difficulty: 'normal'),
      }),
      games: fakes.both,
    );
    final node = tester.getSemantics(find.bySemanticsLabel('스도쿠 · 보통 이어 하기'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.semantics.tap(find.semantics.byLabel('스도쿠 · 보통 이어 하기'));
    await tester.pumpAndSettle();
    expect(fakes.launches.single, isA<ResumeGame>());
    expect(find.byType(FakeGamePage), findsOneWidget);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('도구 버튼: 눌 수 없으면 화면 읽기에 꺼짐으로 알린다', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            ToolButton(icon: const SizedBox(), label: 'on', onPressed: () {}),
            const ToolButton(icon: SizedBox(), label: 'off', onPressed: null),
          ],
        ),
      ),
    );
    SemanticsData data(String label) =>
        tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();
    expect(data('on').flagsCollection.isEnabled, Tristate.isTrue);
    expect(data('off').flagsCollection.isEnabled, Tristate.isFalse);
    handle.dispose();
  });

  testWidgets('도구 버튼: toggled를 주면 꺼짐도 알리고, 켜짐은 surface 바탕', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            ToolButton(
              icon: const SizedBox(),
              label: 'notes off',
              toggled: false,
              onPressed: () {},
            ),
            ToolButton(
              icon: const SizedBox(),
              label: 'notes on',
              active: true,
              toggled: true,
              onPressed: () {},
            ),
            ToolButton(
              icon: const SizedBox(),
              label: 'plain',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    SemanticsData data(String label) =>
        tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();
    expect(data('notes off').flagsCollection.isToggled, Tristate.isFalse);
    expect(data('notes on').flagsCollection.isToggled, Tristate.isTrue);
    expect(data('plain').flagsCollection.isToggled, Tristate.none);
    Material mat(String label) => tester.widget<Material>(
      find
          .ancestor(of: find.text(label), matching: find.byType(Material))
          .first,
    );
    expect(mat('notes on').color, GameColors.surface);
    expect(
      tester.widget<Text>(find.text('notes on')).style!.color,
      GameColors.ink,
    );
    expect(
      tester.widget<Text>(find.text('notes off')).style!.color,
      GameColors.sub,
    );
    handle.dispose();
  });
}
