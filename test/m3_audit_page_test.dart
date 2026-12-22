// M3 검정: 결과 지연 타이머 × 뒤로·새 게임·생명주기, 제스처(탭·길게·끌기) 경계.
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/merge/merge_engine.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:game/src/games/mines/mines_board.dart';
import 'package:game/src/games/mines/mines_engine.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:material_ui/material_ui.dart';

import 'merge_page_test.dart' as mp;
import 'mines_page_test.dart' as mn;
import 'support/harness.dart';
import 'support/mines_fixtures.dart';

Map<String, Object?> recordsOf(MemoryStorage s, String game, String bucket) {
  final rec = jsonDecode(s.values['records.$game']!) as Map;
  return ((rec['b'] as Map)[bucket] as Map).cast<String, Object?>();
}

void lifecycle(WidgetTester tester, List<AppLifecycleState> states) {
  for (final s in states) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

const hideStates = [AppLifecycleState.inactive, AppLifecycleState.hidden];
const showStates = [AppLifecycleState.inactive, AppLifecycleState.resumed];

/// 1024 두 개 → 왼쪽으로 밀면 목표.
final List<int> targetGrid = [1024, 1024, 0, 0, 2, ...List.filled(11, 0)];

/// 목표 숫자를 만드는 수와 동시에 판이 막히는 판(새 타일이 2든 4든 끝).
final List<int> targetAndOverGrid = [
  1024, 1024, 4, 8, //
  16, 32, 64, 128,
  256, 512, 16, 32,
  64, 128, 256, 512,
];

void main() {
  group('숫자 합치기: 목표 카드 지연 × 생명주기', () {
    testWidgets('목표 수 직후(300ms 안) 앱이 가려졌다 돌아오면: 멈춤 시트가 목표 카드 위에 겹치지 않고, '
        '계속하기 뒤 목표 카드 → 계속하기로 시계가 돈다', (tester) async {
      final storage = await mp.resumeWith(tester, mp.mergeSave(targetGrid));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      lifecycle(tester, hideStates);
      await tester.pump();
      // 가려진 동안 저장은 남는다(목표 true).
      expect(mp.savedState(storage)!['target'], isTrue);
      // 가려진 동안 300ms가 지난다.
      await tester.pump(mergeCardDelay * 2);
      await tester.pumpAndSettle();
      lifecycle(tester, showStates);
      await tester.pumpAndSettle();
      // 돌아오면 멈춤 시트 하나만(목표 카드와 겹치지 않음).
      expect(find.text('잠시 멈췄어요'), findsOneWidget);
      expect(find.text('목표 숫자를 만들었어요'), findsNothing);
      expect(mp.page(tester).clock.isRunning, isFalse);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      await mp.waitCard(tester);
      expect(find.text('목표 숫자를 만들었어요'), findsOneWidget);
      expect(find.text('잠시 멈췄어요'), findsNothing);
      expect(mp.page(tester).clock.isRunning, isFalse);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      expect(find.text('목표 숫자를 만들었어요'), findsNothing);
      expect(mp.page(tester).clock.isRunning, isTrue);
      expect(mp.page(tester).isOver, isFalse);
      await unmount(tester);
    });

    testWidgets('목표 수 직후 가려짐 → 돌아와 멈춤 시트 "목록으로": 페이지가 닫히고 저장은 목표 true, '
        '다시 이어 하면 목표 카드가 다시 뜨지 않는다', (tester) async {
      final storage = await mp.resumeWith(tester, mp.mergeSave(targetGrid));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      lifecycle(tester, hideStates);
      await tester.pump(mergeCardDelay * 2);
      await tester.pumpAndSettle();
      lifecycle(tester, showStates);
      await tester.pumpAndSettle();
      await tester.tap(find.text('목록으로'));
      await tester.pumpAndSettle();
      expect(find.byType(MergePage), findsNothing);
      expect(find.text('목표 숫자를 만들었어요'), findsNothing);
      expect(mp.savedState(storage)!['target'], isTrue);
      await tapHomeResume(tester, GameId.merge);
      await mp.waitCard(tester);
      expect(find.byType(MergePage), findsOneWidget);
      expect(find.text('목표 숫자를 만들었어요'), findsNothing);
      await unmount(tester);
    });

    testWidgets('목표 수 직후 가려짐 → 멈춤 시트 "새 게임": 옛 목표 카드가 새 판에 뜨지 않는다', (
      tester,
    ) async {
      final storage = await mp.resumeWith(tester, mp.mergeSave(targetGrid));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      lifecycle(tester, hideStates);
      await tester.pump(mergeCardDelay * 2);
      await tester.pumpAndSettle();
      lifecycle(tester, showStates);
      await tester.pumpAndSettle();
      await tester.tap(find.text('새 게임'));
      await tester.pumpAndSettle();
      await mp.waitCard(tester);
      expect(find.text('목표 숫자를 만들었어요'), findsNothing);
      final p = mp.page(tester);
      expect(p.engine.score, 0);
      expect(p.engine.targetReached, isFalse);
      expect(mp.savedState(storage)!['target'], isFalse);
      expect(storage.values.containsKey('records.merge'), isFalse);
      await unmount(tester);
    });

    testWidgets('목표 카드가 열린 채 가려졌다 돌아오면 멈춤 시트를 겹쳐 띄우지 않는다', (tester) async {
      await mp.resumeWith(tester, mp.mergeSave(targetGrid));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await mp.waitCard(tester);
      lifecycle(tester, hideStates);
      await tester.pump();
      lifecycle(tester, showStates);
      await tester.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsNothing);
      expect(find.text('목표 숫자를 만들었어요'), findsOneWidget);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      expect(mp.page(tester).clock.isRunning, isTrue);
      await unmount(tester);
    });

    testWidgets('목표와 끝이 같은 수: 목표 카드 없이 결과 카드, 기록 bestTile 2048 한 번', (
      tester,
    ) async {
      final storage = await mp.resumeWith(
        tester,
        mp.mergeSave(targetAndOverGrid, score: 10),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(mp.page(tester).isOver, isTrue);
      await mp.waitCard(tester);
      expect(find.text('목표 숫자를 만들었어요'), findsNothing);
      expect(find.text('게임이 끝났어요'), findsOneWidget);
      final all = recordsOf(storage, 'merge', 'all');
      expect(all['bestTile'], 2048);
      expect(all['played'], 1);
      expect(storage.values.containsKey('save.merge'), isFalse);
      await unmount(tester);
    });

    testWidgets('끝 직후(300ms 안) 가려진 채 뒤로 나가도 기록은 한 번만, 저장 부활 없음', (
      tester,
    ) async {
      final storage = await mp.resumeWith(
        tester,
        mp.mergeSave(mp.almostOver, score: 50),
        seed: mp.overSeed(),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      lifecycle(tester, hideStates);
      await tester.pump();
      expect(storage.values.containsKey('save.merge'), isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.pump(mergeCardDelay * 2);
      lifecycle(tester, showStates);
      await tester.pumpAndSettle();
      expect(find.byType(MergePage), findsNothing);
      expect(find.text('게임이 끝났어요'), findsNothing);
      final all = recordsOf(storage, 'merge', 'all');
      expect(all['played'], 1);
      expect(all['bestScore'], 50);
      expect(storage.values.containsKey('save.merge'), isFalse);
      expect(find.byKey(const ValueKey('home-resume-merge')), findsNothing);
    });

    testWidgets('끝 직후 가려졌다 돌아와도 멈춤 시트 없이 결과 카드 하나, 기록 한 번', (tester) async {
      final storage = await mp.resumeWith(
        tester,
        mp.mergeSave(mp.almostOver, score: 50),
        seed: mp.overSeed(),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      lifecycle(tester, hideStates);
      await tester.pump(mergeCardDelay * 2);
      lifecycle(tester, showStates);
      await tester.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsNothing);
      expect(find.text('게임이 끝났어요'), findsOneWidget);
      expect(recordsOf(storage, 'merge', 'all')['played'], 1);
      expect(storage.values.containsKey('save.merge'), isFalse);
      await unmount(tester);
    });
  });

  group('지뢰 찾기: 결과 지연 × 생명주기·앱 내려감', () {
    testWidgets('짐 직후 가려졌다 돌아와도 저장 부활 없음, 결과 카드 하나, losses 1', (tester) async {
      final storage = MemoryStorage({'save.mines': mn.easySave()});
      await pumpGameApp(tester, storage: storage, games: mn.minesGames());
      await mn.resume(tester);
      await tester.tap(mn.cell(0));
      await tester.pump();
      lifecycle(tester, hideStates);
      await tester.pump(minesResultDelay * 2);
      lifecycle(tester, showStates);
      await tester.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsNothing);
      expect(find.text('졌어요'), findsOneWidget);
      expect(storage.values.containsKey('save.mines'), isFalse);
      expect(recordsOf(storage, 'mines', 'easy')['losses'], 1);
      await unmount(tester);
    });

    testWidgets('이김 직후(600ms 안) 뒤로 나가도 bestMs·wins 한 번 남고 이어 하기 없음', (
      tester,
    ) async {
      final storage = MemoryStorage({
        'save.mines': mn.easySave(open: easyOpenAllBut(easyTopMines, {44})),
      });
      await pumpGameApp(tester, storage: storage, games: mn.minesGames());
      await mn.resume(tester);
      await tester.tap(mn.cell(44));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.pump(minesResultDelay * 2);
      await tester.pumpAndSettle();
      expect(find.byType(MinesPage), findsNothing);
      expect(find.text('이겼어요'), findsNothing);
      final easy = recordsOf(storage, 'mines', 'easy');
      expect(easy['wins'], 1);
      expect(easy['bestMs'], greaterThanOrEqualTo(61000));
      expect(storage.values.containsKey('save.mines'), isFalse);
      expect(find.byKey(const ValueKey('home-resume-mines')), findsNothing);
    });

    testWidgets('결과 카드 "목록으로" 뒤에도 기록은 두 번 들어가지 않는다', (tester) async {
      final storage = MemoryStorage({'save.mines': mn.easySave()});
      await pumpGameApp(tester, storage: storage, games: mn.minesGames());
      await mn.resume(tester);
      await tester.tap(mn.cell(0));
      await mn.waitResult(tester);
      await tester.tap(find.text('목록으로'));
      await tester.pumpAndSettle();
      await tester.pump(minesResultDelay * 2);
      expect(recordsOf(storage, 'mines', 'easy')['losses'], 1);
    });
  });

  group('지뢰 찾기 제스처', () {
    Future<void> openEasy(WidgetTester tester) async {
      await pumpGameApp(
        tester,
        storage: MemoryStorage(),
        games: mn.minesGames(),
      );
      await mn.openMines(tester);
    }

    testWidgets('300ms 누르고 떼면 탭(열기), 450ms 누르면 길게(깃발만, 열기 없음)', (tester) async {
      await openEasy(tester);
      final g1 = await tester.startGesture(tester.getCenter(mn.cell(40)));
      await tester.pump(const Duration(milliseconds: 300));
      await g1.up();
      await tester.pump();
      final e = mn.engineOf(tester);
      expect(e.started, isTrue);
      expect(e.isOpen(40), isTrue);
      // 닫힌 칸 하나를 찾아 길게 누른다.
      final closed = [
        for (var i = 0; i < 81; i++)
          if (!e.isOpen(i)) i,
      ].first;
      final g2 = await tester.startGesture(tester.getCenter(mn.cell(closed)));
      await tester.pump(const Duration(milliseconds: 450));
      expect(e.isFlagged(closed), isTrue);
      await g2.up();
      await tester.pump();
      expect(e.isFlagged(closed), isTrue);
      expect(e.isOpen(closed), isFalse);
      expect(e.status, MinesStatus.playing);
      await unmount(tester);
    });

    testWidgets('누른 채 칸 크기만큼 끌면 탭도 길게도 아님(아무 변화 없음)', (tester) async {
      await openEasy(tester);
      final g = await tester.startGesture(tester.getCenter(mn.cell(40)));
      await g.moveBy(const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await g.up();
      await tester.pump();
      final e = mn.engineOf(tester);
      expect(e.started, isFalse);
      final g2 = await tester.startGesture(tester.getCenter(mn.cell(40)));
      await g2.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 500));
      await g2.up();
      await tester.pump();
      expect(e.flagCount, 0);
      expect(e.started, isFalse);
      await unmount(tester);
    });

    testWidgets('칸 사이 간격·판 가장자리를 눌러도 가까운 칸이 열린다(범위 밖 없음)', (tester) async {
      await openEasy(tester);
      final board = find.byKey(const ValueKey('mines-board'));
      final rect = tester.getRect(board);
      final geo = minesGeometry(rect.width, 9);
      // 0번과 1번 칸 사이 간격의 가운데(1번 쪽으로 반올림될 수도 있음) → 둘 중 하나.
      final gapPoint =
          rect.topLeft + Offset(geo.cell + geo.gap / 2, geo.cell / 2);
      await tester.tapAt(gapPoint);
      await tester.pump();
      final e = mn.engineOf(tester);
      expect(e.isOpen(0) || e.isOpen(1), isTrue);
      // 오른쪽 아래 끝 1px 안쪽 → 80번 칸 영역.
      await tester.tapAt(rect.bottomRight - const Offset(1, 1));
      await tester.pump();
      expect(e.isOpen(80) || e.isOver, isTrue);
      await unmount(tester);
    });

    testWidgets('마우스 오른쪽 클릭은 열지 않는다(주 버튼만 탭)', (tester) async {
      await openEasy(tester);
      final g = await tester.startGesture(
        tester.getCenter(mn.cell(40)),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await g.up();
      await tester.pump();
      expect(mn.engineOf(tester).started, isFalse);
      await unmount(tester);
    });
  });

  group('숫자 합치기 제스처', () {
    testWidgets('23px 천천히 끌기는 무시, 24px 넘으면 한 수, 같은 끌기를 계속해도 한 수', (
      tester,
    ) async {
      await mp.resumeWith(tester, mp.mergeSave(mp.single));
      final e = mp.engineOf(tester);
      final g = await tester.startGesture(tester.getCenter(mp.board));
      for (var k = 0; k < 23; k++) {
        await g.moveBy(
          const Offset(1, 0),
          timeStamp: Duration(milliseconds: 100 * k),
        );
      }
      await g.up(timeStamp: const Duration(milliseconds: 3000));
      await tester.pumpAndSettle();
      expect(mp.valuesOf(e), mp.single);
      final g2 = await tester.startGesture(tester.getCenter(mp.board));
      await g2.moveBy(const Offset(30, 0));
      await tester.pump();
      await g2.moveBy(const Offset(0, 200));
      await g2.moveBy(const Offset(-300, 0));
      await g2.up();
      await tester.pumpAndSettle();
      expect(e.valueAt(7), 2, reason: '오른쪽 한 수만');
      expect(mp.valuesOf(e).where((v) => v != 0).length, 2);
      await unmount(tester);
    });

    testWidgets('끝난 판·목표 카드 대기 중에는 스와이프·되돌리기·화면 읽기 동작 모두 무시', (tester) async {
      await mp.resumeWith(tester, mp.mergeSave(targetGrid));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      final before = mp.valuesOf(mp.engineOf(tester));
      await tester.drag(mp.board, const Offset(0, 100));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyU);
      await tester.pump();
      mp.page(tester).slide(MergeDirection.down);
      await tester.pump();
      expect(mp.valuesOf(mp.engineOf(tester)), before);
      await mp.waitCard(tester);
      await unmount(tester);
    });
  });
}
