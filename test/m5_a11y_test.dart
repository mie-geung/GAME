import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/widgets/game_scaffold.dart';
import 'package:game/src/widgets/tool_button.dart';
import 'package:material_ui/material_ui.dart';

import 'support/blocks_fixtures.dart';
import 'support/harness.dart';
import 'support/mines_fixtures.dart';

/// M5 B-15: 접근성 점검. 라벨 있는 터치 영역, 44×44, 글자 대비, 넘침.
/// 판의 칸·카드·스도쿠 숫자판은 docs/accessibility.md 의 예외라 크기 검사에서 뺀다.

/// 게임이 바로 끝나는 블록 저장(다음 조각 o가 나올 자리가 막힘).
String blocksOverSave() => saveJson(
  'blocks',
  elapsedMs: 5000,
  progress: {'kind': 'score', 'value': 0},
  state: blocksState(
    kind: 'i3',
    r: 1,
    x: 7,
    next: ['o', 't'],
    rows: {1: '000100000'},
  ),
);

MemoryStorage allSaved() => MemoryStorage({
  for (final id in GameId.values)
    'save.${id.name}': saveJson(
      id.name,
      difficulty: id.hasDifficulty ? 'normal' : null,
    ),
});

Future<void> expectBasicGuidelines(WidgetTester tester, String where) async {
  await expectLater(
    tester,
    meetsGuideline(labeledTapTargetGuideline),
    reason: where,
  );
}

Future<void> expectFullGuidelines(
  WidgetTester tester,
  String where, {
  bool contrast = true,
}) async {
  await expectBasicGuidelines(tester, where);
  await expectLater(
    tester,
    meetsGuideline(iOSTapTargetGuideline),
    reason: where,
  );
  if (contrast) {
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: where,
    );
  }
}

/// 게임 화면: 위 막대 버튼·도구 버튼(·블록 조작 버튼)이 44×44 이상.
void expectGameButtons(WidgetTester tester, GameId id) {
  final bar = find.byType(BarIconButton);
  expect(bar, findsNWidgets(3), reason: id.name);
  final tools = find.byType(ToolButton);
  final blocks = find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        RegExp(r'^blocks-(left|rotate|right|softDrop|hardDrop)$')
            .hasMatch((w.key! as ValueKey<String>).value),
  );
  for (final f in [bar, tools, blocks]) {
    for (final e in f.evaluate()) {
      final size = tester.getSize(find.byWidget(e.widget).first);
      expect(size.width, greaterThanOrEqualTo(44), reason: '${id.name} $size');
      expect(size.height, greaterThanOrEqualTo(44), reason: '${id.name} $size');
    }
  }
  if (id == GameId.blocks) expect(blocks, findsNWidgets(5));
}

/// 홈에서 [id] 새 판을 연다(난이도 게임은 05에서 쉬움 → 시작하기).
Future<void> openNew(WidgetTester tester, GameId id, bool ko) async {
  // 저절로 움직이는 게임은 pumpAndSettle을 쓰지 않는다.
  if (id == GameId.blocks || id == GameId.shooter || id == GameId.finale) {
    await tapHomeStart(tester, id, settle: false);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    return;
  }
  await tapHomeStart(tester, id);
  if (id.hasDifficulty) {
    await tester.tap(find.text(ko ? '쉬움' : 'Easy'));
    await tester.pumpAndSettle();
    final start = find.text(ko ? '시작하기' : 'Start');
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final locale in const [Locale('ko'), Locale('en')]) {
    final ko = locale.languageCode == 'ko';
    String t(String k, String e) => ko ? k : e;

    group('M5 접근성 (${locale.languageCode})', () {
      for (final saved in [false, true]) {
        testWidgets('홈 6페이지(저장 ${saved ? '있음' : '없음'}): 라벨·44·대비', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await pumpGameApp(
            tester,
            storage: saved ? allSaved() : MemoryStorage(),
            locale: locale,
          );
          for (final id in GameId.values) {
            await showHomeGame(tester, id);
            expect(
              find.byKey(ValueKey('home-resume-${id.name}')),
              saved ? findsOneWidget : findsNothing,
            );
            await expectFullGuidelines(tester, 'home ${id.name}');
          }
          handle.dispose();
          await unmount(tester);
        });
      }

      testWidgets('02 기록과 설정: 라벨·44 (빨강 \'기록 지우기\'는 대비 예외)', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpGameApp(tester, storage: allSaved(), locale: locale);
        await tester.tap(find.byTooltip(t('기록과 설정', 'Records & settings')));
        await tester.pumpAndSettle();
        await expectFullGuidelines(tester, '02', contrast: false);
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();
        await expectFullGuidelines(tester, '02 아래', contrast: false);
        handle.dispose();
        await unmount(tester);
      });

      testWidgets('05 → 03 → 04: 라벨·44·대비', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpGameApp(tester, storage: MemoryStorage(), locale: locale);
        // 오목: 05(난이도 시트).
        await tapHomeStart(tester, GameId.omok);
        await expectFullGuidelines(tester, '05');
        await tester.tap(find.text(t('쉬움', 'Easy')));
        await tester.pumpAndSettle();
        final start = find.text(t('시작하기', 'Start'));
        await tester.ensureVisible(start);
        await tester.pumpAndSettle();
        await tester.tap(start);
        await tester.pumpAndSettle();
        // 03 규칙.
        await tester.tap(find.byTooltip(t('규칙 보기', 'Rules')));
        await tester.pumpAndSettle();
        await expectFullGuidelines(tester, '03');
        await tester.tap(find.text(t('알겠어요', 'Got it')));
        await tester.pumpAndSettle();
        // 04 멈춤.
        await tester.tap(find.byTooltip(t('멈춤', 'Pause')));
        await tester.pumpAndSettle();
        await expectFullGuidelines(tester, '04');
        await tester.tap(find.text(t('계속하기', 'Continue')));
        await tester.pumpAndSettle();
        handle.dispose();
        await unmount(tester);
      });

      testWidgets('16 블록 끝(최고 기록 알약): 라벨·44·대비', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpGameApp(
          tester,
          storage: MemoryStorage({'save.blocks': blocksOverSave()}),
          locale: locale,
        );
        await tapHomeStart(tester, GameId.blocks);
        await tester.pumpAndSettle();
        await tester.tap(find.text(t('계속하기', 'Continue')));
        await tester.pump();
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.tap(find.byKey(const ValueKey('blocks-hardDrop')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text(t('게임이 끝났어요', 'Game over')), findsOneWidget);
        expect(find.text(t('최고 기록', 'New best')), findsOneWidget);
        await expectFullGuidelines(tester, '16');
        handle.dispose();
        await unmount(tester);
      });

      // M5 검정: 위 테스트 이름에 06이 있었지만 실제로는 16(블록 끝)만 봤다.
      // 06(이긴 판 결과 + 최고 기록 알약)을 지뢰 찾기 마지막 한 칸으로 직접 띄워 본다.
      testWidgets('06 이긴 결과(최고 기록 알약): 라벨·44·대비', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpGameApp(
          tester,
          storage: MemoryStorage({
            'save.mines': saveJson(
              'mines',
              difficulty: 'easy',
              elapsedMs: 61000,
              progress: {'kind': 'minesLeft', 'value': 10},
              state: minesState(
                Difficulty.easy,
                mines: easyTopMines,
                open: easyOpenAllBut(easyTopMines, {44}),
              ),
            ),
          }),
          locale: locale,
        );
        await tapHomeStart(tester, GameId.mines);
        await tester.tap(find.byKey(const ValueKey('mines-cell-44')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text(t('이겼어요', 'You won')), findsOneWidget);
        expect(find.text(t('최고 기록', 'New best')), findsOneWidget);
        await expectFullGuidelines(tester, '06');
        handle.dispose();
        await unmount(tester);
      });

      for (final id in GameId.values) {
        testWidgets('게임 화면 ${id.name}: 라벨, 위 막대·도구 버튼 44 이상', (tester) async {
          final handle = tester.ensureSemantics();
          await pumpGameApp(tester, storage: MemoryStorage(), locale: locale);
          await openNew(tester, id, ko);
          expect(tester.takeException(), isNull);
          await expectBasicGuidelines(tester, id.name);
          expectGameButtons(tester, id);
          handle.dispose();
          await unmount(tester);
        });
      }

      for (final size in const [Size(393, 852), Size(320, 568)]) {
        for (final scale in const [1.0, 1.3]) {
          testWidgets(
            '넘침 없음 ${size.width.toInt()}×${size.height.toInt()} ×$scale: 홈 6·02·시트',
            (tester) async {
              await pumpGameApp(
                tester,
                storage: allSaved(),
                locale: locale,
                textScale: scale,
              );
              tester.view.physicalSize = size * 3;
              await tester.pumpAndSettle();
              for (final id in GameId.values) {
                await showHomeGame(tester, id);
                expect(tester.takeException(), isNull, reason: id.name);
              }
              await tester.tap(
                find.byTooltip(t('기록과 설정', 'Records & settings')),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull, reason: '02');
              await tester.drag(find.byType(ListView), const Offset(0, -900));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull, reason: '02 아래');
              await unmount(tester);
            },
          );
        }
      }
    });
  }
}
