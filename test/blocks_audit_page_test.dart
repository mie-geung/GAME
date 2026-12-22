// M2 검정: 블록 내리기 화면의 게임 고리(멈춤·생명주기·시트·뒤로 저장 대기·끝)와
// 입력(누르고 있기·여러 손가락·제스처 충돌·키보드 포커스)을 경계 사례로 본다.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_board.dart';
import 'package:game/src/games/blocks/blocks_pieces.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:material_ui/material_ui.dart';

import 'blocks_page_test.dart' as bp;
import 'support/harness.dart';

/// 쓰기가 늦게 끝나는 저장소(값은 바로 바뀌고 Future만 늦게 끝남 — shared_preferences와 같음).
class SlowStorage implements GameStorage {
  SlowStorage([Map<String, String>? initial]) : values = {...?initial};
  final Map<String, String> values;
  final List<Completer<void>> pending = [];

  @override
  String? getString(String key) => values[key];

  @override
  Future<void> setString(String key, String value) {
    values[key] = value;
    final c = Completer<void>();
    pending.add(c);
    return c.future;
  }

  @override
  Future<void> remove(String key) {
    values.remove(key);
    final c = Completer<void>();
    pending.add(c);
    return c.future;
  }

  void finishAll() {
    for (final c in pending) {
      if (!c.isCompleted) c.complete();
    }
    pending.clear();
  }
}

/// 조각이 돌거나 움직이면 바뀌는 값.
String pose(WidgetTester tester) {
  final e = bp.engineOf(tester);
  return '${e.kind.name} ${e.rotation} ${e.x} ${e.y} ${e.revision}';
}

void main() {
  testWidgets('왼쪽을 누른 채 ‖ → 시트 동안 반복·낙하 없음, 계속해도 반복 다시 안 함', (tester) async {
    await bp.startGame(tester);
    await bp.freshPiece(tester);
    final g = await tester.startGesture(tester.getCenter(bp.button('right')));
    await tester.pump();
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle(); // Ticker가 멈췄으니 끝난다.
    expect(tester.binding.hasScheduledFrame, isFalse);
    final p = pose(tester);
    await bp.advance(tester, 3000);
    expect(pose(tester), p);
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    final x = bp.engineOf(tester).x;
    await bp.advance(tester, 400); // 손가락은 아직 누르고 있다
    expect(bp.engineOf(tester).x, x, reason: '멈춤이 반복을 풀었다');
    await g.up();
    await tester.pump();
    await unmount(tester);
  });

  testWidgets('누른 채 앱 inactive → 멈춤·저장, 반복 풀림, resumed → 04 시트', (
    tester,
  ) async {
    final storage = await bp.startGame(tester);
    await bp.freshPiece(tester);
    final g = await tester.startGesture(tester.getCenter(bp.button('left')));
    await bp.advance(tester, 100);
    bp.setLifecycle(tester, AppLifecycleState.inactive);
    await tester.pump();
    final p = pose(tester);
    expect(bp.page(tester).clock.isRunning, isFalse);
    expect(bp.savedState(storage), bp.engineOf(tester).toJson());
    await bp.advance(tester, 2000);
    expect(pose(tester), p);
    await g.up();
    bp.setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('뒤로: 저장이 늦게 끝나도 그동안 조각이 떨어지지 않는다', (tester) async {
    final storage = SlowStorage();
    await pumpGameApp(tester, storage: storage, games: bp.blocksGames());
    await bp.openBlocks(tester);
    storage.finishAll();
    await bp.freshPiece(tester);
    storage.finishAll();
    final p = pose(tester);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pump();
    await bp.advance(tester, 2500);
    expect(find.byType(BlocksPage), findsOneWidget); // 아직 저장 중
    expect(pose(tester), p);
    // 저장 대기 중 버튼·키도 먹지 않는다.
    await tester.tap(bp.button('hardDrop'));
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(pose(tester), p);
    storage.finishAll();
    await tester.pumpAndSettle();
    expect(find.byType(BlocksPage), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse); // Ticker 정리됨
    expect(storage.values.containsKey('save.blocks'), isTrue);
    await unmount(tester);
  });

  testWidgets('게임 끝: 늦은 저장소에서도 저장이 되살아나지 않는다(뒤로·생명주기)', (tester) async {
    final storage = SlowStorage({'save.blocks': bp.overSave()});
    await pumpGameApp(tester, storage: storage, games: bp.blocksGames());
    await tapHomeStart(tester, GameId.blocks);
    await tester.pumpAndSettle();
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    await bp.advance(tester, 100);
    // 끝나기 직전 연타: 떨어뜨리기 두 번 + Space.
    await tester.tap(bp.button('hardDrop'));
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(bp.page(tester).isOver, isTrue);
    for (var i = 0; i < 5; i++) {
      storage.finishAll();
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('게임이 끝났어요'), findsOneWidget);
    expect(storage.values.containsKey('save.blocks'), isFalse);
    bp.setLifecycle(tester, AppLifecycleState.inactive);
    bp.setLifecycle(tester, AppLifecycleState.hidden);
    storage.finishAll();
    await tester.pump();
    expect(storage.values.containsKey('save.blocks'), isFalse);
    bp.setLifecycle(tester, AppLifecycleState.inactive);
    bp.setLifecycle(tester, AppLifecycleState.resumed);
    // 시스템 뒤로 = 목록으로.
    await tester.binding.handlePopRoute();
    storage.finishAll();
    await tester.pumpAndSettle();
    storage.finishAll();
    await tester.pumpAndSettle();
    expect(find.byType(BlocksPage), findsNothing);
    expect(storage.values.containsKey('save.blocks'), isFalse);
    expect(storage.values.containsKey('records.blocks'), isTrue);
    await unmount(tester);
  });

  testWidgets('이어 하기: 04 시트 동안 시계·조각 멈춤, 키도 무시', (tester) async {
    final storage = MemoryStorage();
    await bp.startGame(tester, storage: storage);
    await bp.freshPiece(tester);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    await tapHomeStart(tester, GameId.blocks);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    final p = pose(tester);
    final ms = bp.page(tester).clock.elapsedMs;
    await bp.advance(tester, 3000);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(pose(tester), p);
    expect(bp.page(tester).clock.elapsedMs, ms);
    await unmount(tester);
  });

  testWidgets('두 손가락으로 같은 버튼: 둘 다 떼야 반복이 멈춘다', (tester) async {
    await bp.startGame(tester);
    await bp.freshPiece(tester);
    final x0 = bp.engineOf(tester).x;
    final c = tester.getCenter(bp.button('right'));
    final a = await tester.startGesture(c, pointer: 7);
    final b = await tester.startGesture(c + const Offset(5, 0), pointer: 8);
    await tester.pump();
    expect(bp.engineOf(tester).x, x0 + 1, reason: '두 번째 손가락은 한 번 더 실행하지 않음');
    await a.up();
    await bp.advance(tester, 176);
    expect(bp.engineOf(tester).x, x0 + 2);
    await b.up();
    final x = bp.engineOf(tester).x;
    await bp.advance(tester, 300);
    expect(bp.engineOf(tester).x, x);
    await unmount(tester);
  });

  testWidgets('왼쪽 누른 채 오른쪽 누름 → 오른쪽이 이기고, 왼쪽 떼도 계속', (tester) async {
    await bp.startGame(tester);
    await bp.freshPiece(tester);
    final x0 = bp.engineOf(tester).x;
    final l = await tester.startGesture(
      tester.getCenter(bp.button('left')),
      pointer: 3,
    );
    await tester.pump();
    final r = await tester.startGesture(
      tester.getCenter(bp.button('right')),
      pointer: 4,
    );
    await tester.pump();
    expect(bp.engineOf(tester).x, x0); // 왼 1 + 오 1
    await l.up();
    await bp.advance(tester, 176);
    expect(bp.engineOf(tester).x, x0 + 1);
    await r.up();
    await unmount(tester);
  });

  testWidgets('누르고 있기 반복 동안 페이지 build가 늘지 않는다(이동은 옆 칸을 안 바꿈)', (tester) async {
    await bp.startGame(tester);
    await bp.freshPiece(tester);
    final g = await tester.startGesture(tester.getCenter(bp.button('left')));
    await tester.pump();
    final builds = bp.page(tester).buildCount;
    await bp.advance(tester, 600);
    expect(bp.page(tester).buildCount, builds);
    await g.up();
    await unmount(tester);
  });

  group('판 제스처 충돌', () {
    Future<void> setup(WidgetTester tester) async {
      await bp.startGame(tester);
      await bp.rotatablePiece(tester);
    }

    testWidgets('가로 3칸 끌기 = 3칸 이동, 돌리기·떨어뜨리기 없음', (tester) async {
      await setup(tester);
      final e = bp.engineOf(tester);
      final r0 = e.rotation, x0 = e.x, locks = e.lockCount;
      final cell = tester.getSize(bp.board).width / 9;
      await tester.dragFrom(
        tester.getCenter(bp.board) - Offset(cell * 2, 0),
        Offset(cell * 3 + 2, 0),
      );
      await tester.pump();
      expect(e.rotation, r0);
      expect(e.x, x0 + 3);
      expect(e.lockCount, locks);
      await unmount(tester);
    });

    testWidgets('빠른 가로 튕기기는 떨어뜨리지 않는다', (tester) async {
      await setup(tester);
      final e = bp.engineOf(tester);
      final locks = e.lockCount;
      await tester.flingFrom(
        tester.getCenter(bp.board),
        const Offset(-40, 8),
        3000,
      );
      await tester.pump();
      expect(e.lockCount, locks);
      await unmount(tester);
    });

    testWidgets('위로 빠르게 밀기·아래로 천천히 끌기는 아무것도 안 함', (tester) async {
      await setup(tester);
      final e = bp.engineOf(tester);
      final p = '${e.rotation} ${e.x} ${e.lockCount}';
      await tester.flingFrom(
        tester.getCenter(bp.board),
        const Offset(0, -120),
        3000,
      );
      await tester.pump();
      expect('${e.rotation} ${e.x} ${e.lockCount}', p);
      await tester.timedDragFrom(
        tester.getCenter(bp.board),
        const Offset(0, 60),
        const Duration(milliseconds: 600),
      );
      await tester.pump();
      expect('${e.rotation} ${e.x} ${e.lockCount}', p);
      await unmount(tester);
    });

    testWidgets('아래로 빠르게 밀기 = 떨어뜨리기 한 번만', (tester) async {
      await setup(tester);
      final e = bp.engineOf(tester);
      final locks = e.lockCount;
      await tester.flingFrom(
        tester.getCenter(bp.board) - const Offset(0, 80),
        const Offset(0, 150),
        3000,
      );
      await tester.pump();
      expect(e.lockCount, locks + 1);
      await unmount(tester);
    });

    testWidgets('조금 흔들린 탭(10px)은 돌리기, 이동 없음', (tester) async {
      await setup(tester);
      final e = bp.engineOf(tester);
      final r0 = e.rotation, x0 = e.x;
      final g = await tester.startGesture(tester.getCenter(bp.board));
      await g.moveBy(const Offset(10, 0));
      await g.up();
      await tester.pump();
      expect(e.x, x0);
      expect(e.rotation, (r0 + 1) % 4);
      await unmount(tester);
    });

    testWidgets('버튼 줄에서 끌어도 판은 움직이지 않는다', (tester) async {
      await setup(tester);
      final e = bp.engineOf(tester);
      final x0 = e.x, r0 = e.rotation;
      await tester.dragFrom(
        tester.getCenter(bp.button('rotate')),
        const Offset(120, 0),
      );
      await tester.pump();
      // 돌리기 버튼은 누르는 순간 한 번 돌 뿐이다.
      expect(e.x, x0);
      expect(e.rotation, isSymmetric(e.kind) ? r0 : (r0 + 1) % 4);
      await unmount(tester);
    });
  });

  testWidgets('끌던 중 멈춤 → 멈춘 동안 끈 거리가 계속한 뒤 튀지 않는다(시트가 열리며 끌기가 취소됨)', (
    tester,
  ) async {
    await bp.startGame(tester);
    await bp.freshPiece(tester);
    final e = bp.engineOf(tester);
    final cell = tester.getSize(bp.board).width / 9;
    final x0 = e.x;
    final g = await tester.startGesture(
      tester.getCenter(bp.board) - Offset(cell * 3, 0),
      pointer: 21,
    );
    await g.moveBy(Offset(cell + 1, 0)); // 한 칸
    await tester.pump();
    expect(e.x, x0 + 1);
    // 손가락을 댄 채 앱이 잠깐 가려졌다 돌아옴 → 04 시트.
    bp.setLifecycle(tester, AppLifecycleState.inactive);
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await g.moveBy(Offset(cell * 0.75, 0)); // 멈춘 동안 3칸 거리
      await tester.pump();
    }
    expect(e.x, x0 + 1);
    bp.setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    await g.moveBy(const Offset(2, 0));
    await tester.pump();
    expect(e.x, x0 + 1, reason: '멈춘 동안 끈 거리가 쌓여 있으면 안 된다');
    await g.up();
    await unmount(tester);
  });

  testWidgets('키보드: P로 멈췄다 계속하면 포커스가 돌아와 화살표가 먹는다', (tester) async {
    await bp.startGame(tester);
    await bp.freshPiece(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    // 시트가 열린 채 P를 또 눌러도 시트가 겹치지 않는다.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    await bp.advance(tester, 400);
    final x0 = bp.engineOf(tester).x;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(bp.engineOf(tester).x, x0 + 1);
    await unmount(tester);
  });

  testWidgets('키 반복: Space 반복은 무시, ↓ 반복은 내리기', (tester) async {
    await bp.startGame(tester);
    await bp.freshPiece(tester);
    final e = bp.engineOf(tester);
    final locks = e.lockCount;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(e.lockCount, locks + 1);
    final y0 = e.y;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(e.y, y0 + 2);
    await unmount(tester);
  });

  testWidgets('다시 하기 직후 홈으로 가면 새 판이 저장된다(끝난 판 아님)', (tester) async {
    final storage = MemoryStorage({'save.blocks': bp.overSave()});
    await pumpGameApp(tester, storage: storage, games: bp.blocksGames());
    await bp.resumeAndContinue(tester);
    await tester.tap(bp.button('hardDrop'));
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('다시 하기'));
    await tester.pump();
    await bp.advance(tester, 100);
    final fresh = bp.engineOf(tester);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(bp.savedState(storage), fresh.toJson());
    await unmount(tester);
  });

  testWidgets('시트·대화상자가 열려 있으면 다음 프레임 요청이 없다(Ticker 꺼짐)', (tester) async {
    await bp.startGame(tester);
    expect(tester.binding.hasScheduledFrame, isTrue); // 달리는 중
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.tapAt(const Offset(10, 10)); // 시트 밖 = 닫기
    await tester.pump();
    await bp.advance(tester, 100);
    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(bp.page(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('BlocksControls: 꺼진 버튼은 누름 표시·실행 없음', (tester) async {
    final pressed = <BlocksAction>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocksControls(
            diameter: 60,
            labels: const ['a', 'b', 'c', 'd', 'e'],
            onDown: pressed.add,
            onUp: (_) {},
            onTap: pressed.add,
            enabled: false,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('blocks-left')));
    await tester.pump();
    expect(pressed, isEmpty);
  });
}
