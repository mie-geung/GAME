import 'package:flutter_test/flutter_test.dart';

import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:game/src/core/game_id.dart';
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
      testWidgets('홈(이어서 줄 포함) 6페이지 각각', (tester) async {
        await pumpGameApp(
          tester,
          storage: MemoryStorage({
            for (final id in GameId.values)
              'save.${id.name}': saveJson(
                id.name,
                difficulty: id.hasDifficulty ? 'normal' : null,
              ),
          }),
          locale: locale,
          textScale: 1.3,
        );
        for (final id in GameId.values) {
          await showHomeGame(tester, id);
          expect(tester.takeException(), isNull, reason: id.name);
          expect(
            find.byKey(ValueKey('home-resume-${id.name}')),
            findsOneWidget,
          );
          expect(find.byTooltip(t('기록과 설정', 'Records & settings')), findsOne);
        }
        await unmount(tester);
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
        await tapHomeStart(tester, GameId.sudoku);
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

  group('홈 화면 읽기', () {
    testWidgets('START 라벨: 저장 없으면 "스도쿠 시작", 글자 START만 읽히지 않는다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpGameApp(
        tester,
        storage: MemoryStorage(),
        games: FakeGames().both,
      );
      expect(find.bySemanticsLabel('스도쿠 시작'), findsOneWidget);
      expect(find.bySemanticsLabel('START'), findsNothing);
      final data = tester
          .getSemantics(find.bySemanticsLabel('스도쿠 시작'))
          .getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      // 이름은 제목(header)으로 읽힌다.
      final name = tester
          .getSemantics(find.bySemanticsLabel('스도쿠'))
          .getSemanticsData();
      expect(name.flagsCollection.isHeader, isTrue);
      handle.dispose();
    });

    testWidgets('저장이 있으면 START 라벨은 "스도쿠 · 보통 이어 하기"', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpGameApp(
        tester,
        storage: MemoryStorage({
          'save.sudoku': saveJson('sudoku', difficulty: 'normal'),
        }),
        games: FakeGames().both,
      );
      expect(find.bySemanticsLabel('스도쿠 · 보통 이어 하기'), findsOneWidget);
      expect(find.bySemanticsLabel('스도쿠 시작'), findsNothing);
      // 이어서 줄은 따로 글자로 읽힌다.
      expect(
        find.bySemanticsLabel(RegExp('^이어서 해요 · 보통 · 12:34')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('START는 화면 읽기의 누르기 동작으로 열린다(저장 있음·없음)', (tester) async {
      final handle = tester.ensureSemantics();
      final fakes = FakeGames();
      await pumpGameApp(
        tester,
        storage: MemoryStorage({
          'save.sudoku': saveJson('sudoku', difficulty: 'normal'),
        }),
        games: fakes.both,
      );
      tester.semantics.tap(find.semantics.byLabel('스도쿠 · 보통 이어 하기'));
      await tester.pumpAndSettle();
      expect(fakes.launches.single, isA<ResumeGame>());
      expect(find.byType(FakeGamePage), findsOneWidget);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      await showHomeGame(tester, GameId.blocks);
      tester.semantics.tap(find.semantics.byLabel('블록 내리기 시작'));
      await tester.pumpAndSettle();
      expect(fakes.launches.last, isA<NewGame>());
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('페이지 라벨과 다음/이전 게임 동작', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpGameApp(tester, storage: MemoryStorage());
      final first = find.semantics.byLabel('8개 중 1번째 게임');
      expect(first, findsOne);
      final data = tester
          .getSemantics(find.bySemanticsLabel('8개 중 1번째 게임'))
          .getSemanticsData();
      final labels = [
        for (final id in data.customSemanticsActionIds ?? const <int>[])
          CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(labels, ['다음 게임']);
      tester.semantics.customAction(
        first,
        const CustomSemanticsAction(label: '다음 게임'),
      );
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      final second = tester
          .getSemantics(find.bySemanticsLabel('8개 중 2번째 게임'))
          .getSemanticsData();
      expect(
        [
          for (final id in second.customSemanticsActionIds ?? const <int>[])
            CustomSemanticsAction.getAction(id)!.label,
        ]..sort(),
        ['다음 게임', '이전 게임'],
      );
      tester.semantics.customAction(
        find.semantics.byLabel('8개 중 2번째 게임'),
        const CustomSemanticsAction(label: '이전 게임'),
      );
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.sudoku);
      await showHomeGame(tester, GameId.finale);
      final last = tester
          .getSemantics(find.bySemanticsLabel('8개 중 8번째 게임'))
          .getSemanticsData();
      expect(
        [
          for (final id in last.customSemanticsActionIds ?? const <int>[])
            CustomSemanticsAction.getAction(id)!.label,
        ],
        ['이전 게임'],
      );
      handle.dispose();
    });

    Future<List<Object?>> announcements(
      WidgetTester tester, {
      required bool screenReader,
    }) async {
      final sent = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            sent.add(message);
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(accessibleNavigation: screenReader);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpGameApp(tester, storage: MemoryStorage());
      await tester.drag(
        find.byKey(const ValueKey('home-pager')),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      return [
        for (final m in sent)
          if (m is Map && m['type'] == 'announce') m,
      ];
    }

    testWidgets('화면 읽기가 켜져 있으면 넘긴 뒤 알림 하나', (tester) async {
      final sent = await announcements(tester, screenReader: true);
      expect(sent, hasLength(1));
      expect(
        ((sent.single! as Map)['data'] as Map)['message'],
        '블록 내리기, 8개 중 2번째 게임',
      );
    });

    testWidgets('화면 읽기가 꺼져 있으면 알림이 없다', (tester) async {
      final sent = await announcements(tester, screenReader: false);
      expect(sent, isEmpty);
    });

    testWidgets('START 터치 영역 ≥ 48, 설정 48×48', (tester) async {
      await pumpGameApp(tester, storage: MemoryStorage());
      final start = tester.getSize(
        find.byKey(const ValueKey('home-start-sudoku')),
      );
      expect(start.width, greaterThanOrEqualTo(48));
      expect(start.height, greaterThanOrEqualTo(48));
      expect(start, const Size(200, 60));
      expect(
        tester.getSize(find.byKey(const ValueKey('home-settings'))),
        const Size(48, 48),
      );
    });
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
