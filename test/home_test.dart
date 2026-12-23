import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/screens/settings_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_game.dart';
import 'support/harness.dart';

/// 꺼진(아직 없는) 지뢰 찾기 게임 정보.
GameInfo _disabledMines() {
  final base = findGame(gameRegistry, GameId.mines)!;
  return GameInfo(
    id: GameId.mines,
    name: base.name,
    tagline: base.tagline,
    rules: base.rules,
    homeSummary: base.homeSummary,
    recordSummary: base.recordSummary,
    buildPage: (_) => const SizedBox.shrink(),
  );
}

String _homeJson(String page) => jsonEncode({'v': 1, 'page': page});

Finder _start(GameId id) => find.byKey(ValueKey('home-start-${id.name}'));
Finder _resume(GameId id) => find.byKey(ValueKey('home-resume-${id.name}'));

/// 점 [i]의 폭(지금 페이지는 18, 나머지 6).
double _dotWidth(WidgetTester tester, int i) =>
    tester.getSize(find.byKey(ValueKey('home-dot-$i'))).width;

void main() {
  group('빈 목록·실제 목록', () {
    testWidgets('켜진 게임이 없으면 로고·설정 아이콘과 안내 한 줄만', (tester) async {
      await pumpGameApp(tester, storage: MemoryStorage(), games: const []);
      expect(find.text('GAME'), findsOneWidget);
      expect(find.byTooltip('기록과 설정'), findsOneWidget);
      expect(find.text('게임을 준비하고 있어요.'), findsOneWidget);
      expect(find.byKey(const ValueKey('home-pager')), findsNothing);
      expect(find.byKey(const ValueKey('home-dots')), findsNothing);
      expect(find.text('START'), findsNothing);
      expect(find.text('Make play easy'), findsNothing);
    });

    testWidgets('8개 게임이 정한 순서이고(Unknown이 맨 앞) 모두 켜져 있으며, 페이지·점이 8개', (
      tester,
    ) async {
      const all = [
        'finale',
        'sudoku',
        'blocks',
        'mines',
        'merge',
        'solitaire',
        'omok',
        'shooter',
      ];
      expect(gameRegistry.map((g) => g.id.name), all);
      expect(gameRegistry.where((g) => g.enabled).map((g) => g.id.name), all);
      await pumpGameApp(tester, storage: MemoryStorage());
      const names = [
        'Unknown',
        '스도쿠',
        '블록 내리기',
        '지뢰 찾기',
        '숫자 합치기',
        '솔리테어',
        '오목',
        '비행기 슈팅',
      ];
      const taglines = [
        '문을 지날 때마다 다른 게임이 돼요',
        '숫자 1~9로 칸을 채워요',
        '떨어지는 블록으로 줄을 채워요',
        '숫자를 보고 지뢰를 피해요',
        '같은 숫자를 밀어서 합쳐요',
        '카드를 무늬별로 모아요',
        '컴퓨터와 다섯 줄 만들기',
        '총알을 피하며 적을 맞혀요',
      ];
      for (final (i, id) in gameRegistry.map((g) => g.id).indexed) {
        await showHomeGame(tester, id);
        expect(currentHomeGame(tester), id);
        expect(
          find.byKey(ValueKey('home-name-${id.name}')),
          findsOneWidget,
          reason: id.name,
        );
        expect(
          tester
              .widget<Text>(find.byKey(ValueKey('home-name-${id.name}')))
              .data,
          names[i],
        );
        expect(find.text(taglines[i]), findsOneWidget, reason: id.name);
        expect(_start(id), findsOneWidget);
        expect(_dotWidth(tester, i), 18);
      }
      for (var i = 0; i < 8; i++) {
        expect(find.byKey(ValueKey('home-dot-$i')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('home-dot-8')), findsNothing);
      expect(find.text('게임을 준비하고 있어요.'), findsNothing);
    });

    testWidgets('게임이 하나면 점 줄이 없다', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: [fakes.plain]);
      expect(_start(GameId.blocks), findsOneWidget);
      expect(find.byKey(const ValueKey('home-dots')), findsNothing);
    });
  });

  group('처음 페이지', () {
    testWidgets('저장·기억이 없으면 첫 페이지(Unknown)', (tester) async {
      await pumpGameApp(tester, storage: MemoryStorage());
      expect(currentHomeGame(tester), GameId.finale);
      expect(_dotWidth(tester, 0), 18);
    });

    testWidgets('저장이 둘이면 savedAt이 큰 게임', (tester) async {
      await pumpGameApp(
        tester,
        storage: MemoryStorage({
          'save.sudoku': saveJson('sudoku', difficulty: 'easy', savedAt: 5),
          'save.merge': saveJson('merge', savedAt: 9),
        }),
      );
      expect(currentHomeGame(tester), GameId.merge);
      expect(_dotWidth(tester, 4), 18);
      expect(_dotWidth(tester, 0), 6);
    });

    testWidgets('꺼진 게임의 저장은 무시하고, 페이지도 만들지 않는다', (tester) async {
      final fakes = FakeGames();
      final disabled = _disabledMines();
      expect(disabled.enabled, isFalse);
      final storage = MemoryStorage({
        'save.mines': saveJson('mines', difficulty: 'normal', savedAt: 900),
        'save.blocks': saveJson('blocks', savedAt: 100),
      });
      await pumpGameApp(
        tester,
        storage: storage,
        games: [...fakes.both, disabled],
      );
      expect(currentHomeGame(tester), GameId.blocks);
      expect(find.byKey(const ValueKey('home-page-mines')), findsNothing);
      expect(find.byKey(const ValueKey('home-dot-2')), findsNothing);
      expect(find.text('지뢰 찾기'), findsNothing);
      await unmount(tester);
    });

    testWidgets('저장이 없고 기억(home)이 blocks면 블록 페이지', (tester) async {
      await pumpGameApp(
        tester,
        storage: MemoryStorage({'home': _homeJson('blocks')}),
      );
      expect(currentHomeGame(tester), GameId.blocks);
    });

    testWidgets('기억이 모르는 id·꺼진 게임·손상이면 첫 페이지', (tester) async {
      for (final raw in [
        _homeJson('chess'),
        _homeJson('mines'),
        'not json',
        jsonEncode({'v': 2, 'page': 'blocks'}),
      ]) {
        await pumpGameApp(
          tester,
          storage: MemoryStorage({'home': raw}),
          games: [...FakeGames().both, _disabledMines()],
        );
        expect(currentHomeGame(tester), GameId.sudoku, reason: raw);
        await unmount(tester);
      }
    });

    testWidgets('저장이 기억보다 우선', (tester) async {
      await pumpGameApp(
        tester,
        storage: MemoryStorage({
          'home': _homeJson('omok'),
          'save.mines': saveJson('mines', difficulty: 'easy'),
        }),
      );
      expect(currentHomeGame(tester), GameId.mines);
    });

    testWidgets('START를 누른 게임을 기억해서, 판이 끝나 저장이 없어도 그 페이지', (tester) async {
      final fakes = FakeGames();
      final storage = MemoryStorage({
        'home': _homeJson('sudoku'),
        'save.blocks': saveJson('blocks', savedAt: 3),
      });
      await pumpGameApp(tester, storage: storage, games: fakes.both);
      // 저장 우선으로 블록 페이지(넘기지 않았으므로 기억은 아직 스도쿠).
      expect(currentHomeGame(tester), GameId.blocks);
      await tester.tap(_start(GameId.blocks));
      await tester.pumpAndSettle();
      expect(jsonDecode(storage.values['home']!), {'v': 1, 'page': 'blocks'});
      await tester.tap(find.byKey(const ValueKey('fake-win')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('처음으로'));
      await tester.pumpAndSettle();
      expect(storage.values.containsKey('save.blocks'), isFalse);
      await unmount(tester);
      await pumpGameApp(tester, storage: storage, games: FakeGames().both);
      expect(currentHomeGame(tester), GameId.blocks);
      await unmount(tester);
    });

    testWidgets('손상된 저장은 버리고 기억으로', (tester) async {
      final storage = MemoryStorage({
        'home': _homeJson('solitaire'),
        'save.merge': '{"v":1,"game":"merge"',
      });
      await pumpGameApp(tester, storage: storage);
      expect(currentHomeGame(tester), GameId.solitaire);
      expect(storage.values.containsKey('save.merge'), isFalse);
    });
  });

  group('넘기기', () {
    testWidgets('왼쪽으로 끌면 다음 페이지, 점이 바뀌고 home 키에 저장', (tester) async {
      final storage = MemoryStorage();
      await pumpGameApp(tester, storage: storage);
      await tester.drag(
        find.byKey(const ValueKey('home-pager')),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.sudoku);
      expect(_dotWidth(tester, 1), 18);
      expect(_dotWidth(tester, 0), 6);
      expect(jsonDecode(storage.values['home']!), {'v': 1, 'page': 'sudoku'});
      // 위 막대는 넘겨도 제자리.
      expect(find.text('GAME'), findsOneWidget);
      expect(tester.getTopLeft(find.text('GAME')).dx, 24);
    });

    testWidgets('첫 페이지에서 오른쪽으로 끌면 그대로', (tester) async {
      final storage = MemoryStorage();
      await pumpGameApp(tester, storage: storage);
      await tester.drag(
        find.byKey(const ValueKey('home-pager')),
        const Offset(300, 0),
      );
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.finale);
      expect(storage.values.containsKey('home'), isFalse);
    });

    testWidgets('마지막 페이지에서 왼쪽으로 끌어도 처음으로 돌아가지 않는다', (tester) async {
      await pumpGameApp(tester, storage: MemoryStorage());
      await showHomeGame(tester, GameId.shooter);
      await tester.drag(
        find.byKey(const ValueKey('home-pager')),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.shooter);
    });

    testWidgets('→ / ← 키로 넘기고, 끝에서는 무시', (tester) async {
      await pumpGameApp(tester, storage: MemoryStorage());
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.finale);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.sudoku);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.finale);
      for (var i = 0; i < 8; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      expect(currentHomeGame(tester), GameId.shooter);
    });

    testWidgets('게임에서 돌아와도 페이지가 튀지 않는다', (tester) async {
      final fakes = FakeGames();
      final storage = MemoryStorage({
        'save.sudoku': saveJson('sudoku', difficulty: 'easy', savedAt: 1),
      });
      await pumpGameApp(tester, storage: storage, games: fakes.both);
      expect(currentHomeGame(tester), GameId.sudoku);
      await tapHomeStart(tester, GameId.blocks);
      await tester.tap(find.byKey(const ValueKey('fake-move')));
      await tester.pump();
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      // 이제 블록 저장이 가장 최근이지만 스도쿠로 튀지 않는다.
      await tester.tap(find.byTooltip('기록과 설정'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      await unmount(tester);
    });
  });

  group('START', () {
    testWidgets('난이도 없는 게임 → 바로 NewGame(null)', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await tapHomeStart(tester, GameId.blocks);
      expect(find.text('난이도를 골라요'), findsNothing);
      final launch = fakes.launches.single as NewGame;
      expect(launch.difficulty, isNull);
      expect(find.byType(FakeGamePage), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('난이도 게임 → 05 시트 → 시작 → NewGame(normal)', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await tapHomeStart(tester, GameId.sudoku);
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
      await tapHomeStart(tester, GameId.sudoku);
      await tester.tapAt(const Offset(200, 100)); // 시트 바깥
      await tester.pumpAndSettle();
      expect(fakes.launches, isEmpty);
      expect(find.byType(FakeGamePage), findsNothing);
      // 시트를 닫은 뒤에는 다시 누를 수 있다(문지기가 풀림).
      await tapHomeStart(tester, GameId.sudoku);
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
      await tapHomeStart(tester, GameId.sudoku);
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();
      expect((fakes.launches.single as NewGame).difficulty, Difficulty.easy);
      await unmount(tester);
    });

    testWidgets('저장 있는 게임 → 시트 없이 ResumeGame', (tester) async {
      final fakes = FakeGames();
      final storage = MemoryStorage({
        'save.sudoku': saveJson('sudoku', difficulty: 'hard'),
      });
      await pumpGameApp(tester, storage: storage, games: fakes.both);
      await tapHomeStart(tester, GameId.sudoku);
      expect(find.text('난이도를 골라요'), findsNothing);
      final launch = fakes.launches.single as ResumeGame;
      expect(launch.save.difficulty, Difficulty.hard);
      expect(fakePage(tester).moves, 3);
      await unmount(tester);
    });

    testWidgets('처음 페이지(가장 최근 저장)의 START → 그 판 이어 하기', (tester) async {
      final fakes = FakeGames();
      final storage = MemoryStorage({
        'save.sudoku': saveJson('sudoku', difficulty: 'hard', savedAt: 1),
        'save.blocks': saveJson('blocks', savedAt: 2),
      });
      await pumpGameApp(tester, storage: storage, games: fakes.both);
      expect(currentHomeGame(tester), GameId.blocks);
      await tester.tap(_start(GameId.blocks));
      await tester.pumpAndSettle();
      final launch = fakes.launches.single as ResumeGame;
      expect(launch.save.game, GameId.blocks);
      await unmount(tester);
    });

    testWidgets('빠르게 두 번 누르면 게임 화면은 하나', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await showHomeGame(tester, GameId.blocks);
      await tester.tap(_start(GameId.blocks));
      await tester.tap(_start(GameId.blocks), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(fakes.launches, hasLength(1));
      expect(find.byType(FakeGamePage), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('빠르게 두 번 누르면 05 시트도 하나', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await tester.tap(_start(GameId.sudoku));
      await tester.tap(_start(GameId.sudoku), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('난이도를 골라요'), findsOneWidget);
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();
      expect(fakes.launches, hasLength(1));
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      // 05 시트가 하나뿐이었으므로 홈으로 바로 돌아온다.
      expect(find.text('난이도를 골라요'), findsNothing);
      expect(_start(GameId.sudoku), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Enter 키 = 지금 페이지 START, 탭과 겹쳐도 하나', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.tap(_start(GameId.blocks), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(fakes.launches, hasLength(1));
      expect((fakes.launches.single as NewGame).difficulty, isNull);
      await unmount(tester);
    });
  });

  group('이어서 줄', () {
    testWidgets('저장 있을 때만: "이어서 해요 · 보통 · 12:34 · 47칸 남음"', (tester) async {
      final fakes = FakeGames();
      final storage = MemoryStorage({
        'save.sudoku': saveJson(
          'sudoku',
          difficulty: 'normal',
          savedAt: 500,
          elapsedMs: 754000,
        ),
      });
      await pumpGameApp(tester, storage: storage, games: fakes.both);
      expect(
        tester.widget<Text>(_resume(GameId.sudoku)).data,
        '이어서 해요 · 보통 · 12:34 · 47칸 남음',
      );
      await showHomeGame(tester, GameId.blocks);
      expect(_resume(GameId.blocks), findsNothing);
      expect(find.textContaining('이어서 해요'), findsNothing);
    });

    testWidgets('영어 문구, 난이도 없는 게임은 난이도 없이, 점수 쉼표', (tester) async {
      final fakes = FakeGames();
      final storage = MemoryStorage({
        'save.sudoku': saveJson('sudoku', difficulty: 'normal', savedAt: 900),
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
      expect(
        tester.widget<Text>(_resume(GameId.sudoku)).data,
        'Continue · Normal · 12:34 · 47 cells left',
      );
      await showHomeGame(tester, GameId.blocks);
      expect(
        tester.widget<Text>(_resume(GameId.blocks)).data,
        'Continue · 01:01 · 8,420 pts',
      );
    });

    testWidgets('모르는 진행 값이면 진행 글 없이', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(
        tester,
        storage: MemoryStorage({
          'save.blocks': saveJson(
            'blocks',
            elapsedMs: 5000,
            progress: {'kind': 'unknown', 'value': 3},
          ),
        }),
        games: fakes.both,
      );
      expect(
        tester.widget<Text>(_resume(GameId.blocks)).data,
        '이어서 해요 · 00:05',
      );
    });

    testWidgets('게임에서 뒤로 오면 줄이 생기고, 결과로 저장이 지워지면 사라진다', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await tapHomeStart(tester, GameId.blocks);
      await tester.tap(find.byKey(const ValueKey('fake-move')));
      await tester.pump();
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      expect(
        tester.widget<Text>(_resume(GameId.blocks)).data,
        '이어서 해요 · 00:00 · 1수',
      );
      // 이어 하기 → 이기기 → 결과 '처음으로' → 저장이 지워져 줄이 없다.
      await tester.tap(_start(GameId.blocks));
      await tester.pumpAndSettle();
      expect(fakes.launches.last, isA<ResumeGame>());
      await tester.tap(find.byKey(const ValueKey('fake-win')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('처음으로'));
      await tester.pumpAndSettle();
      expect(find.byType(FakeGamePage), findsNothing);
      expect(currentHomeGame(tester), GameId.blocks);
      expect(_resume(GameId.blocks), findsNothing);
      await unmount(tester);
    });
  });

  group('기록 요약', () {
    testWidgets('마지막 난이도의 기록, 점수 쉼표', (tester) async {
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
      await showHomeGame(tester, GameId.blocks);
      expect(find.text('최고 12,480'), findsOneWidget);
    });

    testWidgets('기록이 없어도 START 높이가 같다', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(
        tester,
        storage: MemoryStorage({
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
        }),
        games: fakes.both,
      );
      final sudokuStart = tester.getRect(_start(GameId.sudoku));
      await showHomeGame(tester, GameId.blocks);
      final blocksStart = tester.getRect(_start(GameId.blocks));
      expect(blocksStart.top, sudokuStart.top);
      expect(blocksStart.height, sudokuStart.height);
    });

    testWidgets('아주 큰 기록 요약도 작은 화면·큰 글자에서 넘치지 않는다', (tester) async {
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
      await showHomeGame(tester, GameId.blocks);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('2,147,483,647'), findsOneWidget);
    });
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

  testWidgets('Figma 01 홈 v2 위치(393×852, 위 47·아래 34)', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view.viewPadding = const FakeViewPadding(
      top: 47 * 3,
      bottom: 34 * 3,
    );
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await pumpGameApp(
      tester,
      storage: MemoryStorage({
        'save.sudoku': saveJson('sudoku', difficulty: 'normal', savedAt: 5),
      }),
    );
    void near(Rect r, double x, double y, double w, double h, String what) {
      expect(r.left, closeTo(x, 4), reason: '$what x');
      expect(r.top, closeTo(y, 4), reason: '$what y');
      expect(r.width, closeTo(w, 4), reason: '$what w');
      expect(r.height, closeTo(h, 4), reason: '$what h');
    }

    // 글자 폭은 테스트 글꼴(Inter가 아님)에 따라 달라서 자리·높이만 본다.
    final logo = tester.getRect(find.text('GAME'));
    expect(logo.left, 24);
    expect(logo.top, closeTo(60, 4));
    expect(logo.height, closeTo(27, 1));
    final settings = tester.getCenter(find.byTooltip('기록과 설정'));
    expect(settings.dx, closeTo(357, 1));
    expect(settings.dy, closeTo(76, 4));
    for (final id in [GameId.sudoku, GameId.solitaire]) {
      await showHomeGame(tester, id);
      final n = id.name;
      near(
        tester.getRect(find.byKey(ValueKey('home-art-$n'))),
        86.5,
        172,
        220,
        220,
        '$n 그림',
      );
      final name = tester.getRect(find.byKey(ValueKey('home-name-$n')));
      expect(name.top, closeTo(440, 4), reason: '$n 이름');
      expect(name.height, closeTo(41, 4));
      near(tester.getRect(_start(id)), 96.5, 612, 200, 60, '$n START');
      final dots = tester.getRect(find.byKey(const ValueKey('home-dots')));
      expect(dots.top, closeTo(790, 4));
      expect(dots.height, 6);
      final first = tester.getRect(find.byKey(const ValueKey('home-dot-0')));
      final last = tester.getRect(find.byKey(const ValueKey('home-dot-7')));
      // 점 8개: 18 + 6×7 + 사이 8×7 = 116, 가운데 정렬.
      expect(first.left, closeTo(138.5, 1));
      expect(last.right, closeTo(254.5, 1));
    }
    // 이어서 줄은 START 아래 16(Figma y 688).
    await showHomeGame(tester, GameId.sudoku);
    expect(tester.getRect(_resume(GameId.sudoku)).top, closeTo(688, 4));
  });

  group('크기 × 글자 × 언어 × 저장: 6페이지 넘침 없음', () {
    const sizes = [Size(393, 852), Size(375, 667), Size(320, 568)];
    for (final size in sizes) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final locale in const [Locale('ko'), Locale('en')]) {
          for (final saved in const [false, true]) {
            final tag =
                '${size.width.toInt()}×${size.height.toInt()} × $scale × '
                '${locale.languageCode} × ${saved ? '저장 있음' : '저장 없음'}';
            testWidgets(tag, (tester) async {
              await pumpGameApp(
                tester,
                storage: MemoryStorage({
                  if (saved)
                    for (final id in GameId.values)
                      'save.${id.name}': saveJson(
                        id.name,
                        difficulty: id.hasDifficulty ? 'normal' : null,
                        elapsedMs: 359999000,
                        progress: {'kind': 'score', 'value': 2147483647},
                      ),
                }),
                locale: locale,
                textScale: scale,
              );
              tester.view.physicalSize = size * 3;
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              for (final id in GameId.values) {
                await showHomeGame(tester, id);
                expect(tester.takeException(), isNull, reason: id.name);
                expect(
                  _resume(id),
                  saved ? findsOneWidget : findsNothing,
                  reason: id.name,
                );
                // 위 막대와 점은 화면 안에 있다.
                expect(
                  tester
                      .getRect(find.byKey(const ValueKey('home-dots')))
                      .bottom,
                  lessThanOrEqualTo(size.height),
                );
                final settings = tester.getRect(
                  find.byTooltip(
                    locale.languageCode == 'ko'
                        ? '기록과 설정'
                        : 'Records & settings',
                  ),
                );
                expect(settings.right, lessThanOrEqualTo(size.width));
                // START 폭은 화면 안(좌우 여백 24).
                final start = tester.getRect(_start(id));
                expect(start.left, greaterThanOrEqualTo(24 - 0.01));
                expect(start.right, lessThanOrEqualTo(size.width - 24 + 0.01));
              }
              await unmount(tester);
            });
          }
        }
      }
    }

    testWidgets('320×568 글자 2배: START를 세로로 스크롤해 찾아 누를 수 있다', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(
        tester,
        storage: MemoryStorage({
          'save.blocks': saveJson(
            'blocks',
            progress: {'kind': 'score', 'value': 8420},
          ),
        }),
        games: fakes.both,
        textScale: 2.0,
      );
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      final start = _start(GameId.blocks);
      // 처음에는 화면 아래로 밀려 있을 수 있다 → 스크롤해서 보이게 한다.
      await tester.scrollUntilVisible(
        start,
        100,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('home-page-blocks')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      final rect = tester.getRect(start);
      expect(rect.bottom, lessThanOrEqualTo(568));
      expect(rect.top, greaterThanOrEqualTo(0));
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(fakes.launches.single, isA<ResumeGame>());
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('320×568 글자 2배: 세로로 끌어도 페이지는 넘어가지 않는다', (tester) async {
      await pumpGameApp(tester, storage: MemoryStorage(), textScale: 2.0);
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      await tester.pumpAndSettle();
      await showHomeGame(tester, GameId.mines);
      final pager = find.byKey(const ValueKey('home-pager'));
      await tester.drag(pager, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.mines);
      await tester.drag(pager, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.mines);
      // 가로로 끌면 넘어간다.
      await tester.drag(pager, const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.merge);
      expect(tester.takeException(), isNull);
    });
  });
}
