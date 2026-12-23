// M4 검정: 오목 생각 타이머·결과 지연 타이머 × 멈춤·규칙 시트·생명주기·뒤로·새 게임,
// 솔리테어 결과 지연 × 같은 사건들, 솔리테어 끌기 시작 자리.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/omok/omok_page.dart';
import 'package:game/src/games/solitaire/solitaire_board.dart' show CardView;
import 'package:game/src/widgets/game_scaffold.dart';
import 'package:material_ui/material_ui.dart';

import 'omok_page_test.dart' as om;
import 'solitaire_page_test.dart' as so;
import 'support/harness.dart';
import 'support/omok_fixtures.dart';
import 'support/solitaire_fixtures.dart';

Map<String, Object?>? recordsAll(MemoryStorage s, String game) {
  final raw = s.values['records.$game'];
  if (raw == null) return null;
  final rec = jsonDecode(raw) as Map;
  return ((rec['b'] as Map)['all'] as Map?)?.cast<String, Object?>();
}

void life(WidgetTester tester, List<AppLifecycleState> states) {
  for (final s in states) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

const hideAll = [AppLifecycleState.inactive, AppLifecycleState.hidden];
const backAll = [AppLifecycleState.inactive, AppLifecycleState.resumed];

/// 저장된 수와 엔진의 수가 같은지(끝나지 않은 판).
void expectSaveMatches(WidgetTester tester, MemoryStorage s) {
  final e = om.engineOf(tester);
  if (e.isOver) {
    expect(s.values.containsKey('save.omok'), isFalse);
  } else {
    expect(om.savedMoves(s), e.moves);
  }
}

void main() {
  // ---- 오목: 생각 중 타이머 × 사건 ----
  group('오목 생각 타이머 × 사건: 멈춘 동안 백이 두지 않고, 다시 돌면 정확히 한 번', () {
    testWidgets('멈춤 → 계속하기 → 곧바로 다시 멈춤(350ms 안) → 계속하기', (tester) async {
      final chooser = om.ScriptedChooser([pt(7, 8)]);
      final s = await om.startNew(tester, chooser: chooser.call);
      await om.tapPoint(tester, 7, 7);
      for (var k = 0; k < 3; k++) {
        await tester.tap(find.byTooltip('멈춤'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        expect(chooser.calls, 0);
        await tester.tap(find.text('계속하기'));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(chooser.calls, 0);
      await tester.pumpAndSettle();
      await tester.pump(omokThinkDelay);
      expect(chooser.calls, 1);
      expect(om.engineOf(tester).moveCount, 2);
      await tester.pump(const Duration(seconds: 2));
      expect(chooser.calls, 1, reason: '두 번 두지 않음');
      expectSaveMatches(tester, s);
      await unmount(tester);
    });

    testWidgets('생각 중 멈춤 시트 → 새 게임(05 쉬움) → 새 판에 백이 두지 않음, 저장은 빈 판', (
      tester,
    ) async {
      final chooser = om.ScriptedChooser([pt(7, 8)]);
      final s = await om.startNew(tester, chooser: chooser.call);
      await om.tapPoint(tester, 7, 7);
      await tester.tap(find.byTooltip('멈춤'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('새 게임'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('쉬움'));
      await tester.pump();
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(chooser.calls, 0);
      expect(om.engineOf(tester).moveCount, 0);
      expect(om.page(tester).thinking, isFalse);
      expect(find.text('내 차례'), findsOneWidget);
      expect(om.savedMoves(s), isEmpty);
      expect(om.savedJson(s)!['difficulty'], 'easy');
      // 새 판에서 한 수 → 백이 한 번 둔다.
      await om.tapPoint(tester, 3, 3);
      await tester.pump(omokThinkDelay);
      expect(chooser.calls, 1);
      expectSaveMatches(tester, s);
      await unmount(tester);
    });

    testWidgets('생각 중 멈춤 시트 → 새 게임 → 05에서 닫기(취소) → 이어서 백이 한 번', (tester) async {
      final chooser = om.ScriptedChooser([pt(7, 8)]);
      final s = await om.startNew(tester, chooser: chooser.call);
      await om.tapPoint(tester, 7, 7);
      await tester.tap(find.byTooltip('멈춤'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('새 게임'));
      await tester.pumpAndSettle();
      // 시트 바깥(위쪽)을 눌러 닫는다.
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();
      await tester.pump(omokThinkDelay);
      expect(chooser.calls, 1);
      expect(om.engineOf(tester).moveCount, 2);
      expectSaveMatches(tester, s);
      await unmount(tester);
    });

    testWidgets('생각 중 멈춤 시트 → 처음으로 → 홀수 저장, 백 안 둠', (tester) async {
      final chooser = om.ScriptedChooser([pt(7, 8)]);
      final s = await om.startNew(tester, chooser: chooser.call);
      await om.tapPoint(tester, 7, 7);
      await tester.tap(find.byTooltip('멈춤'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('처음으로'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(chooser.calls, 0);
      expect(om.savedMoves(s), [pt(7, 7)]);
      expect(find.byType(OmokPage), findsNothing);
      await unmount(tester);
    });

    testWidgets('생각 중 앱 숨김 → 돌아옴 → 멈춤 시트에서 계속하기 → 백 한 번', (tester) async {
      final chooser = om.ScriptedChooser([pt(7, 8)]);
      final s = await om.startNew(tester, chooser: chooser.call);
      await om.tapPoint(tester, 7, 7);
      life(tester, hideAll);
      await tester.pump(const Duration(seconds: 2));
      life(tester, backAll);
      await tester.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(chooser.calls, 0);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      await tester.pump(omokThinkDelay);
      expect(chooser.calls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(chooser.calls, 1);
      expectSaveMatches(tester, s);
      await unmount(tester);
    });

    testWidgets('생각 중 앱 잠깐 inactive(숨김 없음): 백은 두고 저장은 맞다', (tester) async {
      final chooser = om.ScriptedChooser([pt(7, 8)]);
      final s = await om.startNew(tester, chooser: chooser.call);
      await om.tapPoint(tester, 7, 7);
      life(tester, [AppLifecycleState.inactive]);
      await tester.pump(omokThinkDelay);
      life(tester, [AppLifecycleState.resumed]);
      await tester.pumpAndSettle();
      expect(chooser.calls, 1);
      expect(find.text('잠시 멈췄어요'), findsNothing);
      expectSaveMatches(tester, s);
      await unmount(tester);
    });

    testWidgets('홀수 저장 이어 하기 → 생각 시작 전·중 멈춤 → 백 안 둠 → 계속하기 → 한 번', (
      tester,
    ) async {
      final chooser = om.ScriptedChooser([pt(6, 6)]);
      final s = MemoryStorage({
        'save.omok': saveJson(
          'omok',
          difficulty: 'normal',
          progress: {'kind': 'moves', 'value': 1},
          state: {
            'moves': [pt(7, 7)],
          },
        ),
      });
      await pumpGameApp(
        tester,
        storage: s,
        games: om.omokGames(chooser: chooser.call),
      );
      await tapHomeResume(tester, GameId.omok, settle: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(om.page(tester).thinking, isTrue);
      // 화면 전환 중(생각 350ms 안)에 멈춤 시트.
      unawaited(
        tester.state<GameScaffoldState>(find.byType(GameScaffold)).openPause(),
      );
      await tester.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(chooser.calls, 0);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      await tester.pump(omokThinkDelay);
      expect(chooser.calls, 1);
      expect(om.engineOf(tester).at(pt(6, 6)), Stone.white);
      expectSaveMatches(tester, s);
      await unmount(tester);
    });

    testWidgets('멈춤 시트가 떠 있는 동안 키보드 U·탭은 판을 바꾸지 않음', (tester) async {
      final chooser = om.ScriptedChooser([pt(7, 8)]);
      final s = await om.startNew(tester, chooser: chooser.call);
      await om.tapPoint(tester, 7, 7);
      await tester.pump(omokThinkDelay);
      expect(om.engineOf(tester).moveCount, 2);
      await tester.tap(find.byTooltip('멈춤'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyU);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(om.engineOf(tester).moveCount, 2);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      expectSaveMatches(tester, s);
      await unmount(tester);
    });

    testWidgets('컴퓨터 수로 짐(백 다섯) × 생각 중 멈춤 → 계속하기 → 진 판 1번만 기록', (tester) async {
      final chooser = om.ScriptedChooser([pt(9, 7)]);
      final s = await om.startSaved(
        tester,
        om.whiteFour,
        chooser: chooser.call,
      );
      await om.tapPoint(tester, 14, 14);
      await tester.tap(find.byTooltip('멈춤'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(chooser.calls, 0);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      await tester.pump(omokThinkDelay);
      expect(om.page(tester).isOver, isTrue);
      expect(s.values.containsKey('save.omok'), isFalse);
      await tester.pump(omokResultDelay);
      await tester.pumpAndSettle();
      expect(find.text('졌어요'), findsOneWidget);
      expect(recordsAll(s, 'omok')!['losses'], 1);
      await tester.tap(find.text('처음으로'));
      await tester.pumpAndSettle();
      expect(recordsAll(s, 'omok')!['losses'], 1);
      expect(s.values.containsKey('save.omok'), isFalse);
      await unmount(tester);
    });
  });

  // ---- 결과 지연 × 사건(오목·솔리테어) ----
  for (final game in ['omok', 'solitaire']) {
    group(
      '$game 결과 지연(600ms) × 사건: 기록 정확히 1번, 끝난 저장 부활 없음, 결과 카드 위 멈춤 시트 없음',
      () {
        Future<MemoryStorage> win(WidgetTester tester) async {
          if (game == 'omok') {
            final s = await om.startSaved(tester, om.blackFour);
            await om.tapPoint(tester, 7, 7);
            return s;
          }
          final s = await so.startSaved(tester, so.nearlyWon());
          await tester.tap(find.text('자동 정리'));
          await tester.pump();
          return s;
        }

        void checkEnd(MemoryStorage s) {
          expect(s.values.containsKey('save.$game'), isFalse);
          expect(recordsAll(s, game)!['wins'], 1);
        }

        final events = <String, Future<void> Function(WidgetTester)>{
          '앱 숨김 → 숨은 동안 시간이 다 감 → 돌아옴': (t) async {
            life(t, hideAll);
            await t.pump(const Duration(seconds: 2));
            life(t, backAll);
            await t.pumpAndSettle();
          },
          '앱 숨김 → 시간 전에 돌아옴': (t) async {
            life(t, hideAll);
            await t.pump(const Duration(milliseconds: 100));
            life(t, backAll);
            await t.pump();
            await t.pump(const Duration(seconds: 1));
            await t.pumpAndSettle();
          },
          'inactive만': (t) async {
            life(t, [AppLifecycleState.inactive]);
            await t.pump(const Duration(seconds: 1));
            life(t, [AppLifecycleState.resumed]);
            await t.pumpAndSettle();
          },
          'Esc·P 키(멈춤 시트 열기 시도)': (t) async {
            await t.sendKeyEvent(LogicalKeyboardKey.escape);
            await t.sendKeyEvent(LogicalKeyboardKey.keyP);
            await t.pump(const Duration(seconds: 1));
            await t.pumpAndSettle();
          },
          '‖ 버튼 연타': (t) async {
            for (var k = 0; k < 3; k++) {
              await t.tap(find.byTooltip('멈춤'), warnIfMissed: false);
              await t.pump(const Duration(milliseconds: 50));
            }
            await t.pump(const Duration(seconds: 1));
            await t.pumpAndSettle();
          },
          '규칙 시트 열고 앱 숨김·돌아옴 뒤 닫기': (t) async {
            await t.tap(find.byTooltip('규칙 보기'));
            await t.pumpAndSettle();
            life(t, hideAll);
            await t.pump(const Duration(seconds: 2));
            life(t, backAll);
            await t.pumpAndSettle();
            expect(find.text('잠시 멈췄어요'), findsNothing);
            await t.tap(find.text('알겠어요'));
            await t.pumpAndSettle();
            await t.pump(const Duration(seconds: 1));
            await t.pumpAndSettle();
          },
        };

        events.forEach((name, act) {
          testWidgets(name, (tester) async {
            final s = await win(tester);
            await tester.pump(const Duration(milliseconds: 50));
            expect(s.values.containsKey('save.$game'), isFalse);
            await act(tester);
            expect(find.text('이겼어요'), findsOneWidget);
            expect(find.text('잠시 멈췄어요'), findsNothing);
            checkEnd(s);
            // 카드에서 '처음으로' → 기록은 그대로 1번, 저장 없음, 홈에 이어서 줄 없음.
            await tester.tap(find.text('처음으로'));
            await tester.pumpAndSettle();
            checkEnd(s);
            expect(find.byKey(ValueKey('home-resume-$game')), findsNothing);
            expect(find.textContaining('이어서 해요'), findsNothing);
            await unmount(tester);
            checkEnd(s);
          });
        });

        testWidgets('숨김 중 뒤로(시스템) → 카드 없이 기록 1번', (tester) async {
          final s = await win(tester);
          life(tester, hideAll);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tester.pump(const Duration(seconds: 1));
          life(tester, backAll);
          await tester.pumpAndSettle();
          expect(find.text('이겼어요'), findsNothing);
          checkEnd(s);
          await unmount(tester);
          checkEnd(s);
        });

        testWidgets('결과 카드 → 새 게임 → 곧바로 뒤로: 옛 판 기록 1번, 새 판 저장', (tester) async {
          final s = await win(tester);
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();
          await tester.tap(find.text('새 게임'));
          await tester.pumpAndSettle();
          if (game == 'omok') {
            await tester.tap(find.text('시작하기'));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byTooltip('뒤로'));
          await tester.pumpAndSettle();
          expect(recordsAll(s, game)!['wins'], 1);
          expect(s.values.containsKey('save.$game'), isTrue);
          await unmount(tester);
          expect(recordsAll(s, game)!['wins'], 1);
        });
      },
    );
  }

  // ---- 솔리테어 끌기 시작 자리 ----
  group('솔리테어 끌기: 손가락을 댄 카드가 잡힌다(끌기 문턱만큼 움직인 자리가 아니라)', () {
    testWidgets('열 가운데 앞면 카드 띠(24px)를 잡고 위로 먼저 움직여도 그 카드부터 묶음이 간다', (
      tester,
    ) async {
      await so.startSaved(
        tester,
        solitaireState(cols: ['Ks Qh Jc 10d 9s', 'Qd', '', '', '', '', '']),
      );
      final e = so.engineOf(tester);
      final jc = tester.getRect(so.cardFinder(card('Jc')));
      final qd = tester.getRect(so.cardFinder(card('Qd')));
      final down = Offset(jc.center.dx, jc.top + 4);
      final g = await tester.startGesture(down);
      // 위로 먼저 40px(끌기 문턱을 넘김) → 옆 열 Qd 위로.
      for (var k = 0; k < 4; k++) {
        await g.moveBy(const Offset(0, -10));
        await tester.pump();
      }
      final target = Offset(qd.center.dx, qd.bottom + 10);
      final now = down + const Offset(0, -40);
      await g.moveBy(target - now);
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(e.column(1), cards('Qd Jc 10d 9s'));
      expect(e.column(0), cards('Ks Qh'));
      await unmount(tester);
    });

    testWidgets('맨 위 카드 왼쪽 끝을 잡고 왼쪽으로 끌어도 그 카드가 잡히고, 카드는 손가락을 따라간다', (
      tester,
    ) async {
      await so.startSaved(
        tester,
        solitaireState(cols: ['9c', '8h', '', '', '', '', '']),
      );
      final e = so.engineOf(tester);
      // 끄는 동안에는 카드 그림만 옮긴다(자리 상자는 그대로).
      final face = find.descendant(
        of: so.cardFinder(card('8h')),
        matching: find.byType(CardView),
      );
      final h8 = tester.getRect(face);
      final down = Offset(h8.left + 3, h8.center.dy);
      final g = await tester.startGesture(down);
      for (var k = 0; k < 5; k++) {
        await g.moveBy(const Offset(-8, 0));
        await tester.pump();
      }
      // 카드가 손가락과 같은 만큼 움직였다(뒤처지지 않음).
      final moved = tester.getRect(face);
      expect(moved.center.dx - h8.center.dx, closeTo(-40, 0.5));
      final c9 = tester.getRect(so.cardFinder(card('9c')));
      await g.moveBy(
        Offset(c9.center.dx - (down.dx - 40), 0) + const Offset(0, 24),
      );
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(e.column(0), cards('9c 8h'));
      await unmount(tester);
    });
  });
}
