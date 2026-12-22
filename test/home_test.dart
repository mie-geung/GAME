import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/screens/settings_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_game.dart';
import 'support/harness.dart';

void main() {
  testWidgets('켜진 게임이 없으면 안내 한 줄만 보인다', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage(), games: const []);
    expect(find.text('GAME'), findsOneWidget);
    expect(find.text('Make play easy'), findsOneWidget);
    expect(find.text('게임'), findsOneWidget);
    expect(find.text('게임을 준비하고 있어요.'), findsOneWidget);
    expect(find.text('이어 하기'), findsNothing);
    expect(find.text('스도쿠'), findsNothing);
  });

  testWidgets('꺼진 게임의 저장은 이어 하기 카드·목록에 나오지 않는다', (tester) async {
    // M4부터 실제 목록은 모두 켜져 있으므로, 꺼진 게임을 넣은 가짜 목록으로 본다.
    final fakes = FakeGames();
    final base = findGame(gameRegistry, GameId.mines)!;
    final disabled = GameInfo(
      id: GameId.mines,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (_) => const SizedBox.shrink(),
    );
    expect(disabled.enabled, isFalse);
    final storage = MemoryStorage({
      'save.mines': saveJson('mines', difficulty: 'normal', savedAt: 900),
    });
    await pumpGameApp(
      tester,
      storage: storage,
      games: [...fakes.both, disabled],
    );
    expect(find.text('이어 하기'), findsNothing);
    expect(find.text('지뢰 찾기'), findsNothing);
    expect(find.text('스도쿠'), findsOneWidget);
    // 켜진 게임의 저장이 함께 있으면 그것만 카드에 나온다(더 최근인 꺼진 저장은 무시).
    await unmount(tester);
    storage.values['save.sudoku'] = saveJson(
      'sudoku',
      difficulty: 'easy',
      savedAt: 100,
    );
    await pumpGameApp(
      tester,
      storage: storage,
      games: [...fakes.both, disabled],
    );
    expect(find.text('이어 하기'), findsOneWidget);
    expect(find.text('스도쿠 · 쉬움'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('6개 게임이 Figma 순서이고, 모두 켜져 있다', (tester) async {
    const all = ['sudoku', 'blocks', 'mines', 'merge', 'solitaire', 'omok'];
    expect(gameRegistry.map((g) => g.id.name), all);
    expect(gameRegistry.where((g) => g.enabled).map((g) => g.id.name), all);
    // 실제 목록으로 띄우면 6개 모두 보이고 안내 글은 없다.
    await pumpGameApp(tester, storage: MemoryStorage());
    for (final name in ['스도쿠', '블록 내리기', '지뢰 찾기', '숫자 합치기', '솔리테어', '오목']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.text('게임을 준비하고 있어요.'), findsNothing);
  });

  testWidgets('가짜 게임 목록과 저장 없을 때 카드 숨김', (tester) async {
    final fakes = FakeGames();
    await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
    expect(find.text('스도쿠'), findsOneWidget);
    expect(find.text('숫자 1~9로 칸을 채워요'), findsOneWidget);
    expect(find.text('블록 내리기'), findsOneWidget);
    expect(find.text('이어 하기'), findsNothing);
    expect(find.text('게임을 준비하고 있어요.'), findsNothing);
  });

  testWidgets('저장이 있으면 이어 하기 카드(가장 최근 것)', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'save.sudoku': saveJson(
        'sudoku',
        difficulty: 'normal',
        savedAt: 500,
        elapsedMs: 754000,
      ),
      'save.blocks': saveJson(
        'blocks',
        savedAt: 100,
        progress: {'kind': 'score', 'value': 8420},
      ),
    });
    await pumpGameApp(tester, storage: storage, games: fakes.both);
    expect(find.text('이어 하기'), findsOneWidget);
    expect(find.text('스도쿠 · 보통'), findsOneWidget);
    expect(find.text('12:34 · 47칸 남음'), findsOneWidget);
  });

  testWidgets('영어 진행 글자와 점수 쉼표', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'save.blocks': saveJson(
        'blocks',
        elapsedMs: 61000,
        progress: {'kind': 'score', 'value': 8420},
      ),
    });
    await pumpGameApp(
      tester,
      storage: storage,
      games: fakes.both,
      locale: const Locale('en'),
    );
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Block Drop'), findsNWidgets(2));
    expect(find.text('01:01 · 8,420 pts'), findsOneWidget);
  });

  testWidgets('홈 목록 오른쪽에 기록 요약(마지막 난이도)', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'records.sudoku': jsonEncode({
        'v': 1,
        'last': 'normal',
        'b': {
          'easy': {
            'wins': 1,
            'losses': 0,
            'draws': 0,
            'played': 1,
            'bestMs': 171000,
          },
          'normal': {
            'wins': 1,
            'losses': 0,
            'draws': 0,
            'played': 1,
            'bestMs': 252000,
          },
        },
      }),
      'records.blocks': jsonEncode({
        'v': 1,
        'b': {
          'all': {
            'wins': 0,
            'losses': 0,
            'draws': 0,
            'played': 3,
            'bestScore': 12480,
          },
        },
      }),
    });
    await pumpGameApp(tester, storage: storage, games: fakes.both);
    expect(find.text('최고 04:12'), findsOneWidget);
    expect(find.text('최고 12,480'), findsOneWidget);
  });

  testWidgets('난이도 게임 탭 → 05 시트 → 시작 → NewGame(normal)', (tester) async {
    final fakes = FakeGames();
    await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
    await tester.tap(find.text('스도쿠'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsOneWidget);
    expect(find.text('빈칸이 적어요'), findsOneWidget);
    // 보통이 미리 선택돼 있다.
    expect(
      tester.getSemantics(find.text('보통')),
      matchesSemantics(
        isSelected: true,
        hasSelectedState: true,
        isButton: true,
        isInMutuallyExclusiveGroup: true,
        label: '보통\n적당히 생각해야 해요',
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(fakes.launches, hasLength(1));
    final launch = fakes.launches.single as NewGame;
    expect(launch.difficulty, Difficulty.normal);
    expect(find.byType(FakeGamePage), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('05 시트에서 다른 난이도를 고를 수 있고, 닫으면 아무것도 열지 않는다', (tester) async {
    final fakes = FakeGames();
    await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
    await tester.tap(find.text('스도쿠'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 100)); // 시트 바깥
    await tester.pumpAndSettle();
    expect(fakes.launches, isEmpty);
    await tester.tap(find.text('스도쿠'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('어려움'));
    await tester.pump();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect((fakes.launches.single as NewGame).difficulty, Difficulty.hard);
    await unmount(tester);
  });

  testWidgets('05 시트는 기록의 마지막 난이도를 미리 고른다', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'records.sudoku': jsonEncode({'v': 1, 'last': 'easy', 'b': {}}),
    });
    await pumpGameApp(tester, storage: storage, games: fakes.both);
    await tester.tap(find.text('스도쿠'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect((fakes.launches.single as NewGame).difficulty, Difficulty.easy);
    await unmount(tester);
  });

  testWidgets('난이도 없는 게임 탭 → 바로 NewGame(null)', (tester) async {
    final fakes = FakeGames();
    await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
    await tester.tap(find.text('블록 내리기'));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    final launch = fakes.launches.single as NewGame;
    expect(launch.difficulty, isNull);
    await unmount(tester);
  });

  testWidgets('저장 있는 게임 탭 → ResumeGame', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'save.sudoku': saveJson('sudoku', difficulty: 'hard'),
    });
    await pumpGameApp(tester, storage: storage, games: fakes.both);
    await tester.tap(find.byKey(const ValueKey('game-sudoku')));
    await tester.pumpAndSettle();
    expect(find.text('난이도를 골라요'), findsNothing);
    final launch = fakes.launches.single as ResumeGame;
    expect(launch.save.difficulty, Difficulty.hard);
    expect(fakePage(tester).moves, 3);
    await unmount(tester);
  });

  testWidgets('이어 하기 카드 탭 → ResumeGame(가장 최근)', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'save.sudoku': saveJson('sudoku', difficulty: 'hard', savedAt: 1),
      'save.blocks': saveJson('blocks', savedAt: 2),
    });
    await pumpGameApp(tester, storage: storage, games: fakes.both);
    await tester.tap(find.byKey(const ValueKey('continue-card')));
    await tester.pumpAndSettle();
    final launch = fakes.launches.single as ResumeGame;
    expect(launch.save.game.name, 'blocks');
    await unmount(tester);
  });

  testWidgets('게임에서 뒤로 오면 저장되어 이어 하기 카드가 생긴다', (tester) async {
    final fakes = FakeGames();
    await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
    await tester.tap(find.text('블록 내리기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fake-move')));
    await tester.pump();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.text('이어 하기'), findsOneWidget);
    expect(find.text('00:00 · 1수'), findsOneWidget);
  });

  testWidgets('설정 아이콘 → 기록과 설정', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage());
    await tester.tap(find.byTooltip('기록과 설정'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
  });

  testWidgets('아주 큰 기록 요약도 작은 화면·큰 글자에서 줄을 넘치지 않는다', (tester) async {
    await pumpGameApp(
      tester,
      storage: MemoryStorage({
        'records.blocks':
            '{"v":1,"b":{"all":{"wins":0,"losses":0,"draws":0,"played":1,'
            '"bestScore":2147483647}}}',
      }),
      games: FakeGames().both,
      textScale: 1.3,
    );
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('2,147,483,647'), findsOneWidget);
  });
}
