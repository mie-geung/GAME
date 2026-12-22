import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/theme/game_colors.dart';
import 'package:game/src/widgets/game_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_game.dart';
import 'support/harness.dart';

/// 홈에서 가짜 게임을 연다.
Future<FakeGames> _open(
  WidgetTester tester, {
  bool difficulty = false,
  MemoryStorage? storage,
  bool showInfo = true,
  Widget? infoLeading,
  Widget? infoBar,
  bool showNewBest = true,
}) async {
  final fakes = FakeGames()
    ..showInfo = showInfo
    ..infoLeading = infoLeading
    ..infoBar = infoBar
    ..showNewBest = showNewBest;
  await pumpGameApp(
    tester,
    storage: storage ?? MemoryStorage(),
    games: fakes.both,
  );
  if (difficulty) {
    await tapHomeStart(tester, GameId.sudoku);
    await tester.tap(find.text('시작하기'));
  } else {
    await tapHomeStart(tester, GameId.blocks);
  }
  await tester.pumpAndSettle();
  return fakes;
}

void main() {
  testWidgets('위 막대: 이름, 정보 줄, 안내, 아이콘 라벨', (tester) async {
    await _open(tester, difficulty: true);
    expect(find.text('스도쿠'), findsOneWidget);
    expect(find.text('normal'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('fake hint'), findsOneWidget);
    expect(find.byTooltip('뒤로'), findsOneWidget);
    expect(find.byTooltip('규칙 보기'), findsOneWidget);
    expect(find.byTooltip('멈춤'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('infoLeading: 정보 줄 왼쪽 글 앞에 4 띄워 놓고, 화면 읽기에서는 뺀다', (tester) async {
    final handle = tester.ensureSemantics();
    const lead = Tooltip(
      message: 'lead-tip',
      child: SizedBox(key: ValueKey('lead'), width: 18, height: 18),
    );
    await _open(tester, infoLeading: lead);
    expect(find.byKey(const ValueKey('lead')), findsOneWidget);
    final leadRight = tester.getTopRight(find.byKey(const ValueKey('lead'))).dx;
    final textLeft = tester.getTopLeft(find.text('score 0')).dx;
    expect(textLeft - leadRight, 4);
    expect(find.bySemanticsLabel('lead-tip'), findsNothing);
    handle.dispose();
  });

  testWidgets('showInfo: false면 정보 줄(왼쪽 글·시간) 대신 빈칸 20', (tester) async {
    await _open(tester, difficulty: true, showInfo: false);
    expect(find.text('스도쿠'), findsOneWidget);
    expect(find.text('normal'), findsNothing);
    expect(find.text('00:00'), findsNothing);
    // 위 막대(48) 아래 20 뒤에 판이 온다.
    expect(tester.getTopLeft(find.byKey(const ValueKey('fake-moves'))).dy, 68);
    // 시계는 보이지 않아도 잰다.
    expect(fakePage(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('infoBar: 정보 줄을 통째로 바꾸고(시간 글자 없음), 여백 위 4·아래 16', (tester) async {
    const bar = SizedBox(key: ValueKey('bar'), height: 30);
    await _open(tester, difficulty: true, infoBar: bar);
    expect(find.byKey(const ValueKey('bar')), findsOneWidget);
    expect(find.text('normal'), findsNothing);
    expect(find.text('00:00'), findsNothing);
    final barRect = tester.getRect(find.byKey(const ValueKey('bar')));
    expect(barRect.top, 48 + 4);
    expect(barRect.left, 16);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('fake-moves'))).dy,
      barRect.bottom + 16,
    );
    // 시계는 보이지 않아도 잰다.
    expect(fakePage(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('finishGame showNewBest: false면 첫 이김에도 최고 기록 알약이 없다', (
    tester,
  ) async {
    final storage = MemoryStorage();
    await _open(tester, storage: storage, showNewBest: false);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    expect(find.text('Won'), findsOneWidget);
    expect(find.text('최고 기록'), findsNothing);
    // 기록은 그대로 들어갔다.
    expect(storage.values['records.blocks'], contains('"wins":1'));
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
  });

  testWidgets('finishGame showNewBest 기본값(true)이면 첫 이김에 알약', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    expect(find.text('최고 기록'), findsOneWidget);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
  });

  testWidgets('? → 03 시트: 시계가 멈추고, 닫으면 다시 간다', (tester) async {
    await _open(tester);
    final page = fakePage(tester);
    expect(page.clock.isRunning, isTrue);
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    expect(find.text('블록 내리기 규칙'), findsOneWidget);
    expect(find.text('가로줄이 가득 차면 사라지고 점수를 얻어요.'), findsOneWidget);
    expect(page.clock.isRunning, isFalse);
    expect(page.lastPaused, isTrue);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    expect(find.text('블록 내리기 규칙'), findsNothing);
    expect(page.clock.isRunning, isTrue);
    expect(page.lastPaused, isFalse);
    await unmount(tester);
  });

  testWidgets('‖ → 04 시트 → 계속하기', (tester) async {
    await _open(tester);
    final page = fakePage(tester);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    expect(find.text('지금 상태는 자동으로 저장돼요. 나중에 이어서 할 수 있어요.'), findsOneWidget);
    expect(page.clock.isRunning, isFalse);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    expect(page.clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('04 시트 바깥을 눌러도 계속한다', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 80));
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsNothing);
    expect(fakePage(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('04 → 새 게임(난이도 없음) → 바로 새 판', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('fake-move')));
    await tester.pump();
    expect(fakePage(tester).moves, 1);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    expect(fakePage(tester).moves, 0);
    expect(fakePage(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('04 → 새 게임(난이도 게임) → 05(현재 난이도 선택) → 시작', (tester) async {
    await _open(tester, difficulty: true);
    await tester.tap(find.byKey(const ValueKey('fake-move')));
    await tester.pump();
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('쉬움'));
    await tester.pump();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(fakePage(tester).difficulty, Difficulty.easy);
    expect(fakePage(tester).moves, 0);
    await unmount(tester);
  });

  testWidgets('05를 닫으면 04로 돌아가지 않고 다시 시작한다', (tester) async {
    await _open(tester, difficulty: true);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 80));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    expect(fakePage(tester).clock.isRunning, isTrue);
    expect(fakePage(tester).difficulty, Difficulty.normal);
    await unmount(tester);
  });

  testWidgets('04 → 처음으로: 저장하고 홈으로', (tester) async {
    final storage = MemoryStorage();
    final fakes = await _open(tester, storage: storage);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(fakes.saveCalls, 1);
    expect(find.byType(FakeGamePage), findsNothing);
    expect(storage.values.containsKey('save.blocks'), isTrue);
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsOneWidget);
  });

  testWidgets('뒤로 버튼 → 저장하고 홈으로', (tester) async {
    final fakes = await _open(tester);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(fakes.saveCalls, 1);
    expect(find.byType(FakeGamePage), findsNothing);
  });

  testWidgets('시스템 뒤로 → 저장하고 홈으로', (tester) async {
    final fakes = await _open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(fakes.saveCalls, 1);
    expect(find.byType(FakeGamePage), findsNothing);
  });

  testWidgets('끝난 판(isOver)은 뒤로 가도 저장하지 않는다', (tester) async {
    final storage = MemoryStorage();
    final fakes = await _open(tester, storage: storage);
    await tester.tap(find.byKey(const ValueKey('fake-move')));
    await tester.pump();
    expect(fakes.saveCalls, 1);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    // 결과 카드: 저장은 지워졌다.
    expect(find.text('Won'), findsOneWidget);
    expect(storage.values.containsKey('save.blocks'), isFalse);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(find.byType(FakeGamePage), findsNothing);
    expect(fakes.saveCalls, 1);
    expect(storage.values.containsKey('save.blocks'), isFalse);
    expect(find.byKey(const ValueKey('home-resume-blocks')), findsNothing);
  });

  testWidgets('앱이 가려졌다 돌아오면 저장하고 04 시트를 띄운다', (tester) async {
    final fakes = await _open(tester);
    final page = fakePage(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(fakes.saveCalls, 1); // inactive에서 저장
    expect(page.clock.isRunning, isTrue); // 보통 게임은 inactive에선 안 멈춤
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(fakes.saveCalls, 2);
    expect(page.clock.isRunning, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('잠시 멈췄어요'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    expect(page.clock.isRunning, isFalse);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    expect(page.clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('잠깐 inactive였다 돌아오면 시트 없이 계속한다', (tester) async {
    await _open(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsNothing);
    expect(fakePage(tester).clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('끝난 판은 생명주기에도 저장하지 않는다', (tester) async {
    final fakes = await _open(tester);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fakes.saveCalls, 0);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    await unmount(tester);
  });

  testWidgets('결과 카드 새 게임(난이도 게임) → 05 → 새 판, 기록이 남는다', (tester) async {
    final storage = MemoryStorage();
    await _open(tester, difficulty: true, storage: storage);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    expect(find.text('스도쿠 · 보통'), findsOneWidget);
    expect(find.text('최고 기록'), findsOneWidget);
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    await tester.tap(find.text('어려움'));
    await tester.pump();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    final page = fakePage(tester);
    expect(page.difficulty, Difficulty.hard);
    expect(page.isOver, isFalse);
    expect(page.clock.isRunning, isTrue);
    expect(storage.values.containsKey('records.${GameId.sudoku.name}'), isTrue);
    await unmount(tester);
  });

  testWidgets('결과 카드 새 게임 → 05를 닫으면 결과 카드로 돌아간다', (tester) async {
    await _open(tester, difficulty: true);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 80));
    await tester.pumpAndSettle();
    expect(find.text('Won'), findsOneWidget);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(find.byType(FakeGamePage), findsNothing);
  });

  testWidgets('멈춤 버튼은 끝난 판에서 꺼지고 새 판에서 다시 켜진다', (tester) async {
    IconButton pauseButton() => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('멈춤'),
        matching: find.byType(IconButton),
      ),
    );
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    expect(pauseButton().onPressed, isNull);
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(pauseButton().onPressed, isNotNull);
    await unmount(tester);
  });

  testWidgets('저장이 실패(예외)해도 뒤로 가면 처음으로 나간다', (tester) async {
    final fakes = await _open(tester);
    fakes.failSave = true;
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(fakes.saveCalls, greaterThan(0));
    expect(find.byType(FakeGamePage), findsNothing);
    // 홈(가로로 넘기는 페이지)으로 돌아왔다.
    expect(find.byKey(const ValueKey('home-pager')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-start-blocks')), findsOneWidget);
  });

  testWidgets('저장이 실패(예외)해도 앱 숨김·돌아오기는 오류 없이 멈춤 시트를 띄운다', (tester) async {
    final fakes = await _open(tester);
    fakes.failSave = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(tester.takeException(), isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('‖ → 새 게임: 멈춤(true)을 알렸으면 새 판에서 풀림(false)도 알린다', (tester) async {
    await _open(tester);
    final page = fakePage(tester);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    expect(page.lastPaused, isTrue);
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(page.lastPaused, isFalse);
    expect(page.clock.isRunning, isTrue);
    await unmount(tester);
  });

  testWidgets('‖ → 새 게임 → 05에서 고르면 멈춤 풀림(false)을 알린다', (tester) async {
    await _open(tester, difficulty: true);
    final page = fakePage(tester);
    await tester.tap(find.byTooltip('멈춤'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 게임'));
    await tester.pumpAndSettle();
    expect(page.lastPaused, isTrue);
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(fakePage(tester).lastPaused, isFalse);
    await unmount(tester);
  });

  testWidgets('끝난 판의 꺼진 멈춤 아이콘은 흐린 색으로 그린다', (tester) async {
    Color pauseColor() {
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byTooltip('멈춤'),
          matching: find.byType(CustomPaint),
        ),
      );
      return (paint.painter! as LineIconPainter).color;
    }

    await _open(tester);
    expect(pauseColor(), GameColors.ink);
    await tester.tap(find.byKey(const ValueKey('fake-win')));
    await tester.pumpAndSettle();
    expect(pauseColor(), isNot(GameColors.ink));
    expect(pauseColor().a, lessThan(1));
    await unmount(tester);
  });

  testWidgets('나가려고 저장하는 사이 멈춤·규칙을 눌러도 화면에 갇히지 않는다', (tester) async {
    for (final button in ['멈춤', '규칙 보기']) {
      await _open(tester, storage: SlowStorage());
      await tester.tap(find.byTooltip('뒤로'));
      await tester.tap(find.byTooltip(button));
      await tester.pumpAndSettle();
      expect(find.text('잠시 멈췄어요'), findsNothing, reason: button);
      expect(find.byType(FakeGamePage), findsNothing, reason: button);
      expect(find.byKey(const ValueKey('home-pager')), findsOneWidget);
      await unmount(tester);
    }
  });
}
