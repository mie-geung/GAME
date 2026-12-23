import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/music.dart';
import 'package:game/src/core/settings.dart';
import 'package:game/src/core/sound.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_board.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:game/src/games/finale/finale_sound.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/merge/merge_engine.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:game/src/games/omok/omok_page.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/games/solitaire/solitaire_page.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_sound.dart';
import 'support/harness.dart';
import 'support/sudoku_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('소리 파일', () {
    test('모두 앱에 들어 있고, 남는 파일이 없다', () async {
      for (final a in [
        for (final s in Sfx.values) s.asset,
        for (final t in Track.values) t.asset,
      ]) {
        expect((await rootBundle.load(a)).lengthInBytes, greaterThan(500));
      }
      List<String> names(String dir) =>
          [for (final f in Directory(dir).listSync()) f.path]..sort();
      expect(
        names('assets/audio/sfx'),
        [for (final s in Sfx.values) s.asset]..sort(),
      );
      expect(
        names('assets/audio/music'),
        [for (final t in Track.values) t.asset]..sort(),
      );
    });

    test('효과음 파일마다 출처가 적혀 있다', () {
      final credits = File('assets/audio/CREDITS.txt').readAsStringSync();
      for (final s in Sfx.values) {
        expect(credits, contains(RegExp('\\b${s.name}=')), reason: s.name);
      }
      for (final t in Track.values) {
        expect(credits, contains('- ${t.file}:'));
      }
    });
  });

  group('DeviceSoundPlayer', () {
    const channel = DeviceSoundPlayer.defaultChannel;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('이름과 파일을 휴대폰에 넘긴다', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c);
        return null;
      });
      DeviceSoundPlayer()
        ..prepare()
        ..play(Sfx.foe)
        ..startMusic(GameMusic.quiet)
        ..pauseMusic()
        ..resumeMusic()
        ..stopMusic();
      await Future<void>.delayed(Duration.zero);
      expect(calls.map((c) => c.method), [
        'prepare',
        'play',
        'startMusic',
        'pauseMusic',
        'resumeMusic',
        'stopMusic',
      ]);
      expect((calls[0].arguments as Map)['sounds'], hasLength(25));
      expect(calls[1].arguments, {'name': 'foe', 'volume': 0.55});
      expect((calls[2].arguments as Map)['tracks'], [
        'assets/audio/music/contemplation.m4a',
        'assets/audio/music/november_snow.m4a',
      ]);
    });

    test('소리 기능이 없거나 오류가 나도 앱은 그대로', () async {
      DeviceSoundPlayer().play(Sfx.tap);
      messenger.setMockMethodCallHandler(
        channel,
        (c) async => throw PlatformException(code: 'x'),
      );
      DeviceSoundPlayer().play(Sfx.tap);
      await Future<void>.delayed(Duration.zero);
    });
  });

  group('GameMusic', () {
    late FakeSoundPlayer player;
    late GameSettings settings;
    late GameMusic music;
    final page = Object();
    setUp(() {
      player = FakeSoundPlayer();
      settings = GameSettings(MemoryStorage());
      music = GameMusic(settings, player);
      addTearDown(music.dispose);
    });

    test('조용한 게임은 두 곡을 번갈아 먼저 튼다', () {
      for (final g in [GameId.sudoku, GameId.omok, GameId.blocks]) {
        music
          ..enter(page, g)
          ..leave(page);
      }
      expect(player.started, [
        [Track.contemplation, Track.novemberSnow],
        [Track.novemberSnow, Track.contemplation],
        [Track.contemplation, Track.novemberSnow],
      ]);
    });

    test('비행기 슈팅과 마지막 게임은 제 곡', () {
      music
        ..enter(page, GameId.shooter)
        ..enter(page, GameId.finale);
      expect(player.started, [
        [Track.outThere],
        [Track.chase],
      ]);
      expect(player.music, ['start', 'stop', 'start']);
    });

    test('늦게 닫힌 옛 화면은 새 화면의 음악을 끄지 않는다', () {
      final a = Object(), b = Object();
      music
        ..enter(a, GameId.sudoku)
        ..enter(b, GameId.mines)
        ..hold(a, true)
        ..leave(a);
      expect(player.isPlaying, isTrue);
      music.leave(b);
      expect(player.isPlaying, isFalse);
    });

    test('설정·멈춤·가려짐이 모두 풀려야 다시 난다', () async {
      final binding = TestWidgetsFlutterBinding.instance;
      music.enter(page, GameId.merge);
      music.hold(page, true);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await settings.setMusic(false);
      expect(player.music, ['start', 'pause']);
      music.hold(page, false);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(player.isPlaying, isFalse);
      await settings.setMusic(true);
      expect(player.music, ['start', 'pause', 'resume']);
    });

    test('음악을 끄고 들어가면 시작하지 않고, 켜면 그때 시작한다', () async {
      await settings.setMusic(false);
      music.enter(page, GameId.sudoku);
      expect(player.music, isEmpty);
      await settings.setMusic(true);
      expect(player.music, ['start']);
    });
  });

  test('스도쿠: 가로줄이나 세로줄이 다 맞으면 한 줄 완성', () {
    final puzzle = knownSudoku();
    final e = SudokuEngine(puzzle);
    var lines = 0;
    for (var i = 0; i < 81; i++) {
      if (e.isGiven(i)) continue;
      e.select(i);
      final before = e.isLineDone(i);
      e.input(puzzle.solution[i]);
      expect(before, isFalse);
      if (e.isLineDone(i)) lines++;
    }
    expect(lines, greaterThanOrEqualTo(9));
    expect(e.isSolved, isTrue);
  });

  test('마지막 게임의 모든 신호에 소리가 정해져 있다', () {
    final silent = [
      for (final s in StageId.values)
        for (final c in StageCue.values)
          if (cueSound(s, c) == null) (s, c),
    ];
    expect(silent, [(StageId.sudoku, StageCue.danger)]);
  });

  /// 게임을 열고 낸 소리를 비운 뒤 돌려준다.
  Future<FakeSoundPlayer> open(WidgetTester tester, GameId id) async {
    final sound = FakeSoundPlayer();
    await pumpGameApp(
      tester,
      storage: MemoryStorage(),
      games: [findGame(gameRegistry, id)!],
      sound: sound,
    );
    await tester.tap(find.text('START'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    if (id.hasDifficulty) {
      await tester.tap(find.text('시작하기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    return sound;
  }

  testWidgets('블록 내리기: 돌리기와 떨어뜨리기 소리', (tester) async {
    final sound = await open(tester, GameId.blocks);
    sound.take();
    final page = tester.state<BlocksPageState>(find.byType(BlocksPage));
    page.act(BlocksAction.hardDrop);
    expect(sound.take(), [Sfx.land]);
    page.act(BlocksAction.left);
    expect(sound.take(), isEmpty);
    await unmount(tester);
  });

  testWidgets('솔리테어: 새 판은 섞는 소리, 덱은 넘기는 소리', (tester) async {
    final sound = await open(tester, GameId.solitaire);
    expect(sound.take(), [Sfx.tap, Sfx.shuffle]);
    final page = tester.state<SolitairePageState>(find.byType(SolitairePage));
    page.drawStock();
    expect(sound.take(), [Sfx.deal]);
    await unmount(tester);
  });

  testWidgets('숫자 합치기: 밀기만 하면 미는 소리, 합치면 합치는 소리', (tester) async {
    final sound = await open(tester, GameId.merge);
    sound.take();
    final page = tester.state<MergePageState>(find.byType(MergePage));
    for (var i = 0; i < 40; i++) {
      page.slide(MergeDirection.values[i % 4]);
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(sound.played, containsAll([Sfx.slide, Sfx.merge]));
    await unmount(tester);
  });

  testWidgets('지뢰 찾기: 여는 소리와 깃발 소리', (tester) async {
    final sound = await open(tester, GameId.mines);
    sound.take();
    final page = tester.state<MinesPageState>(find.byType(MinesPage));
    page.tapCell(0);
    expect(sound.take(), [Sfx.open]);
    page.longPressCell(
      Iterable<int>.generate(81).firstWhere((i) => !page.engine.isOpen(i)),
    );
    expect(sound.take(), [Sfx.flag]);
    await unmount(tester);
  });

  testWidgets('오목: 돌 놓는 소리', (tester) async {
    final sound = await open(tester, GameId.omok);
    sound.take();
    final page = tester.state<OmokPageState>(find.byType(OmokPage));
    page.tapPoint(112, direct: true);
    expect(sound.take(), [Sfx.stone]);
    await tester.pump(const Duration(seconds: 2));
    expect(sound.take(), [Sfx.stone], reason: '컴퓨터가 둔 돌');
    await unmount(tester);
  });

  testWidgets('효과음을 끄면 음악만 난다', (tester) async {
    final sound = FakeSoundPlayer();
    await pumpGameApp(
      tester,
      storage: MemoryStorage({
        'settings': '{"v":1,"sound":false,"music":true,"haptics":false}',
      }),
      games: [findGame(gameRegistry, GameId.solitaire)!],
      sound: sound,
    );
    await tester.tap(find.text('START'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(sound.played, isEmpty);
    expect(sound.isPlaying, isTrue);
    await unmount(tester);
  });

  testWidgets('모든 게임: 열면 음악이 나고, 멈추면 그치고, 나가면 끝난다', (tester) async {
    for (final game in gameRegistry) {
      final sound = FakeSoundPlayer();
      await pumpGameApp(
        tester,
        storage: MemoryStorage(),
        games: [game],
        sound: sound,
      );
      expect(sound.prepared, 1);
      expect(sound.music, isEmpty, reason: '첫 화면은 조용하다');
      await tester.tap(find.text('START'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      if (game.hasDifficulty) {
        await tester.tap(find.text('시작하기'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      }
      expect(sound.isPlaying, isTrue, reason: game.id.name);
      await tester.tap(find.byTooltip('멈춤'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(sound.music.last, 'pause', reason: game.id.name);
      await tester.tap(find.text('계속하기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(sound.music.last, 'resume', reason: game.id.name);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(sound.music.last, 'stop', reason: game.id.name);
      expect(sound.started, hasLength(1));
      await unmount(tester);
    }
  });
}
