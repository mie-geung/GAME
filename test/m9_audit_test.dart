import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/feedback.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/music.dart';
import 'package:game/src/core/settings.dart';
import 'package:game/src/core/sound.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_board.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:game/src/games/finale/finale_page.dart';
import 'package:game/src/games/finale/finale_run.dart';
import 'package:game/src/games/finale/finale_sound.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/merge/merge_engine.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:game/src/games/mines/mines_engine.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/omok/omok_page.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/games/shooter/shooter_engine.dart';
import 'package:game/src/games/shooter/shooter_page.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';
import 'package:game/src/games/solitaire/solitaire_page.dart';
import 'package:game/src/games/sudoku/sudoku_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_sound.dart';
import 'support/harness.dart';
import 'support/shooter_bot.dart';
import 'support/sudoku_fixtures.dart';

/// M9 검정(효과음·음악). 만든 쪽과 따로 썼다.
///
/// '확인' 하나 = 한 가지 물음 × 한 가지 상황. 상황마다 이름표를 붙여
/// **같은 이름표는 두 번 세지 않고**, 통과한 것만 센다.
/// ① 음악 상태를 따로 만든 참조 모델과 견주고,
/// ② 게임을 실제로 두며 난 소리를 판의 앞뒤 변화에서 거꾸로 구한 소리와 견주고,
/// ③ 소리 파일과 휴대폰 쪽 코드의 이름이 서로 맞는지 본다.

final Map<String, Set<String>> views = {};

/// [view] 묶음에서 [key] 상황 하나를 확인한다.
void see(String view, String key, Object? actual, Object? expected) {
  expect(actual, expected, reason: '$view · $key');
  (views[view] ??= {}).add(key);
}

/// 명령을 받는 휴대폰 흉내. 앞뒤가 맞지 않는 명령이면 실패한다.
class StrictPlayer implements SoundPlayer {
  String state = 'none'; // none·playing·paused
  List<Track> tracks = const [];
  int commands = 0;

  @override
  void prepare() {}
  @override
  void play(Sfx sfx) {}

  @override
  void startMusic(List<Track> tracks) {
    expect(state, 'none', reason: '멈추지 않고 새로 틀었다');
    expect(tracks, isNotEmpty);
    this.tracks = tracks;
    _to('playing');
  }

  @override
  void pauseMusic() {
    expect(state, 'playing', reason: '나지 않는 음악을 멈췄다');
    _to('paused');
  }

  @override
  void resumeMusic() {
    expect(state, 'paused', reason: '멈춘 적 없는 음악을 이었다');
    _to('playing');
  }

  @override
  void stopMusic() {
    expect(state, isNot('none'), reason: '없는 음악을 껐다');
    tracks = const [];
    _to('none');
  }

  void _to(String s) {
    state = s;
    commands++;
  }
}

/// GameMusic이 지켜야 할 것을 가장 단순하게 적은 모델.
class MusicModel {
  Object? owner;
  GameId? game;
  bool music = true, held = false, hidden = false, started = false;
  int quietEntries = 0;

  bool get playing => owner != null && music && !held && !hidden;

  void settle() => started = started || playing;

  void enter(Object o, GameId g) {
    owner = o;
    game = g;
    held = started = false;
    if (g != GameId.shooter && g != GameId.finale) quietEntries++;
    settle();
  }

  void leave(Object o) {
    if (o != owner) return;
    owner = null;
    held = started = false;
  }

  void hold(Object o, bool v) {
    if (o == owner) held = v;
    settle();
  }

  List<Track> get tracks => !started
      ? const []
      : switch (game!) {
          GameId.shooter => const [Track.outThere],
          GameId.finale => const [Track.chase],
          _ =>
            quietEntries.isOdd
                ? const [Track.contemplation, Track.novemberSnow]
                : const [Track.novemberSnow, Track.contemplation],
        };

  String get state => !started ? 'none' : (playing ? 'playing' : 'paused');
}

class Rig {
  Rig() {
    music = GameMusic(settings, player);
    addTearDown(dispose);
  }
  final player = StrictPlayer();
  final settings = GameSettings(MemoryStorage());
  late final GameMusic music;
  final model = MusicModel();
  final a = Object(), b = Object();
  bool _gone = false;

  void dispose() {
    if (_gone) return;
    _gone = true;
    show();
    music.dispose();
  }

  void life(AppLifecycleState s) =>
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(s);

  void hide() {
    life(AppLifecycleState.inactive);
    model.hidden = true;
  }

  void show() {
    life(AppLifecycleState.resumed);
    model
      ..hidden = false
      ..settle();
  }

  void setMusic(bool v) {
    settings.setMusic(v);
    model
      ..music = v
      ..settle();
  }

  void enter(Object o, GameId g) {
    music.enter(o, g);
    model.enter(o, g);
  }

  void leave(Object o) {
    music.leave(o);
    model.leave(o);
  }

  void hold(Object o, bool v) {
    music.hold(o, v);
    model.hold(o, v);
  }

  String get real => '${player.state} ${player.tracks}';
  String get want => '${model.state} ${model.tracks}';
}

final musicOps = <String, void Function(Rig r)>{
  '음악 켬': (r) => r.setMusic(true),
  '음악 끔': (r) => r.setMusic(false),
  '시트 열림': (r) => r.hold(r.a, true),
  '시트 닫힘': (r) => r.hold(r.a, false),
  '남의 시트 열림': (r) => r.hold(r.b, true),
  '남의 시트 닫힘': (r) => r.hold(r.b, false),
  '가려짐': (r) => r.hide(),
  '돌아옴': (r) => r.show(),
  '나가기': (r) => r.leave(r.a),
  '남이 나감': (r) => r.leave(r.b),
  '다른 화면이 조용한 게임을 엶': (r) => r.enter(r.b, GameId.merge),
  '다른 화면이 비행기를 엶': (r) => r.enter(r.b, GameId.shooter),
};

/// 가짜 소리와 함께 [id] 게임 하나를 연다.
Future<FakeSoundPlayer> openGame(
  WidgetTester t,
  GameId id, {
  Widget Function(GameLaunch launch)? page,
  MemoryStorage? storage,
  bool resume = false,
}) async {
  final sound = FakeSoundPlayer();
  final base = findGame(gameRegistry, id)!;
  await pumpGameApp(
    t,
    storage: storage ?? MemoryStorage(),
    sound: sound,
    games: [
      GameInfo(
        id: id,
        enabled: true,
        name: base.name,
        tagline: base.tagline,
        rules: base.rules,
        difficulties: base.difficulties,
        difficultyHint: base.difficultyHint,
        homeSummary: base.homeSummary,
        recordSummary: base.recordSummary,
        buildPage: page ?? base.buildPage,
      ),
    ],
  );
  await t.tap(find.byKey(ValueKey('home-start-${id.name}')));
  await t.pump();
  if (id.hasDifficulty && !resume) {
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.text('시작하기'));
    await t.pump();
  }
  return sound;
}

Future<void> settleRoute(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

String finaleSave(StageId stage, int lap) => saveJson(
  'finale',
  progress: {'kind': 'stage', 'value': lap * 10 + 1},
  state: {
    'lap': lap,
    'stage': stage.name,
    'fails': 0,
    'order': [for (final s in plainOrder) s.name],
  },
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('음악 상태', () {
    test('모든 상태 × 모든 일: 참조 모델과 같다', () {
      for (final g in GameId.values) {
        for (final on in [true, false]) {
          for (final held in [true, false]) {
            for (final hidden in [true, false]) {
              for (final late in [true, false]) {
                for (final op in musicOps.entries) {
                  final r = Rig();
                  // [late]면 끄거나 가린 채로 들어간다(음악을 튼 적이 없다).
                  if (!late) r.enter(r.a, g);
                  if (!on) r.setMusic(false);
                  if (hidden) r.hide();
                  if (late) r.enter(r.a, g);
                  if (held) r.hold(r.a, true);
                  final before = r.player.commands;
                  op.value(r);
                  final key =
                      '${g.name} 음악$on 시트$held 가림$hidden 늦게$late ${op.key}';
                  see('음악: 상태와 곡', key, r.real, r.want);
                  // 같은 일을 또 해도 휴대폰에 아무것도 보내지 않는다.
                  if (!op.key.contains('엶')) {
                    final n = r.player.commands;
                    expect(n - before, lessThanOrEqualTo(1), reason: key);
                    op.value(r);
                    expect(r.player.commands, n, reason: key);
                  }
                  r.dispose();
                }
              }
            }
          }
        }
      }
    });

    test('무작위로 마구 섞어도 참조 모델과 같다', () {
      for (var seed = 0; seed < 300; seed++) {
        final random = Random(seed);
        final r = Rig();
        final log = <String>[];
        for (var i = 0; i < 60; i++) {
          final k = random.nextInt(musicOps.length + 3);
          if (k < musicOps.length) {
            final op = musicOps.entries.elementAt(k);
            log.add(op.key);
            op.value(r);
          } else {
            final g = GameId.values[random.nextInt(GameId.values.length)];
            log.add('엶 ${g.name}');
            r.enter(random.nextBool() ? r.a : r.b, g);
          }
          expect(r.real, r.want, reason: '씨앗 $seed: ${log.join(' → ')}');
        }
        see('음악: 무작위 순서', '씨앗 $seed', r.real, r.want);
        r
          ..show()
          ..leave(r.a)
          ..leave(r.b);
        see('음악: 다 나가면 끝', '씨앗 $seed', r.player.state, 'none');
        r.dispose();
      }
    });

    test('앱이 가려지는 모든 단계를 지나도 멈춤 한 번, 이음 한 번', () {
      const down = [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ];
      for (final g in GameId.values) {
        for (var depth = 1; depth <= 3; depth++) {
          final r = Rig()..enter(Object(), g);
          final n = r.player.commands;
          for (final s in down.take(depth)) {
            r.life(s);
          }
          see('음악: 가려지는 깊이', '${g.name} $depth', r.player.state, 'paused');
          for (final s in down.take(depth - 1).toList().reversed) {
            r.life(s);
          }
          r.life(AppLifecycleState.resumed);
          see('음악: 돌아오는 깊이', '${g.name} $depth', r.player.commands - n, 2);
          r.dispose();
        }
      }
    });
  });

  group('설정', () {
    const odd = <Object?>[true, false, null, 'true', 1, <Object?>[]];
    test('저장된 글자의 모든 조합: 틀린 값은 기본값, 음악이 없으면 소리를 따른다', () {
      for (final v in <Object?>[1, 2, null, '1']) {
        for (final sound in odd) {
          for (final music in odd) {
            for (final haptics in odd) {
              final s = GameSettings(
                MemoryStorage({
                  'settings': jsonEncode({
                    'v': ?v,
                    'sound': ?sound,
                    'music': ?music,
                    'haptics': ?haptics,
                  }),
                }),
              );
              final wantSound = v == 1 && sound is bool ? sound : true;
              see(
                '설정: 옛 저장 읽기',
                '$v/$sound/$music/$haptics',
                (s.sound, s.music, s.haptics),
                (
                  wantSound,
                  v == 1 && music is bool ? music : wantSound,
                  v == 1 && haptics is bool ? haptics : true,
                ),
              );
            }
          }
        }
      }
    });

    test('여덟 조합에서 하나를 바꾸면 그것만 바뀌어 남는다', () async {
      for (var bits = 0; bits < 8; bits++) {
        for (var k = 0; k < 3; k++) {
          final storage = MemoryStorage();
          final s = GameSettings(storage);
          bool bit(int b, int i) => b & (1 << i) != 0;
          Future<void> put(int b) async {
            await s.setSound(bit(b, 0));
            await s.setMusic(bit(b, 1));
            await s.setHaptics(bit(b, 2));
          }

          await put(bits);
          final next = bits ^ (1 << k);
          await put(next);
          final again = GameSettings(storage);
          see(
            '설정: 바꾸고 다시 읽기',
            '$bits→$next',
            (again.sound, again.music, again.haptics),
            (bit(next, 0), bit(next, 1), bit(next, 2)),
          );
        }
      }
    });

    test('효과음 × 부르는 법 × 설정: 켠 것만, 꼭 한 번', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var haptics = 0;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method.startsWith('Haptic')) haptics++;
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final kinds = <String, void Function(GameFeedback f, Sfx? s)>{
        'tap': (f, s) => f.tap(s),
        'place': (f, s) => f.place(s),
        'success': (f, s) => f.success(s),
        'error': (f, s) => f.error(s),
        'sound': (f, s) => f.sound(s),
      };
      for (final soundOn in [true, false]) {
        for (final hapticsOn in [true, false]) {
          final settings = GameSettings(MemoryStorage());
          await settings.setSound(soundOn);
          await settings.setHaptics(hapticsOn);
          // 음악 설정은 효과음에 영향을 주지 않는다.
          await settings.setMusic(!soundOn);
          for (final kind in kinds.entries) {
            for (final sfx in [null, ...Sfx.values]) {
              final player = FakeSoundPlayer();
              haptics = 0;
              kind.value(GameFeedback(settings, player), sfx);
              see(
                '효과음: 설정과 진동',
                '${kind.key} ${sfx?.name} 소리$soundOn 진동$hapticsOn',
                (player.played.length, player.played.firstOrNull, haptics),
                (
                  soundOn && sfx != null ? 1 : 0,
                  soundOn ? sfx : null,
                  hapticsOn && kind.key != 'sound' ? 1 : 0,
                ),
              );
            }
          }
        }
      }
    });
  });

  group('게임을 두며 난 소리 = 판이 바뀐 것', () {
    testWidgets('숫자 합치기', (t) async {
      for (var seed = 0; seed < 4; seed++) {
        final sound = await openGame(
          t,
          GameId.merge,
          page: (l) => MergePage(launch: l, random: Random(seed)),
        );
        await settleRoute(t);
        sound.take();
        final p = t.state<MergePageState>(find.byType(MergePage));
        final r = Random(seed + 50);
        List<int> grid() => [
          for (var i = 0; i < MergeEngine.cells; i++)
            p.engine.tileAt(i)?.value ?? 0,
        ];
        for (var i = 0; i < 260 && !p.isOver; i++) {
          final d = MergeDirection.values[r.nextInt(4)];
          final before = grid();
          p.slide(d);
          final after = grid();
          int filled(List<int> g) => g.where((v) => v > 0).length;
          final want = <Sfx>[
            if (before.join() == after.join())
              ...[]
            else if (p.engine.isOver)
              Sfx.fail
            // 옮기기만 하면 새 타일 하나가 늘고, 합치면 그보다 적다.
            else if (filled(after) == filled(before) + 1)
              Sfx.slide
            else
              Sfx.merge,
          ];
          see('숫자 합치기', '${before.join(',')} ${d.name}', sound.take(), want);
          if (i % 40 == 39 && !p.isOver && p.engine.canUndo) {
            await t.pump();
            await t.tap(find.text('되돌리기'));
            see('숫자 합치기', '되돌리기 $seed/$i', sound.take(), [Sfx.back]);
          }
        }
        await t.pump(const Duration(seconds: 1));
        await unmount(t);
      }
    });

    testWidgets('스도쿠', (t) async {
      final solution = digitsOf(knownSolution);
      for (var seed = 0; seed < 5; seed++) {
        final sound = await openGame(
          t,
          GameId.sudoku,
          page: (l) =>
              SudokuPage(launch: l, generate: fixedGenerator(knownSudoku)),
        );
        await settleRoute(t);
        sound.take();
        final p = t.state<SudokuPageState>(find.byType(SudokuPage));
        final e = p.engine;
        final r = Random(seed);
        List<int> board() => [for (var i = 0; i < 81; i++) e.valueAt(i)];
        Future<void> press(int cell, int d) async {
          e.select(cell);
          final before = board();
          await t.sendKeyEvent(
            LogicalKeyboardKey(LogicalKeyboardKey.digit0.keyId + d),
          );
          final after = board();
          final row = cell ~/ 9 * 9, col = cell % 9;
          bool full(int start, int step) =>
              [for (var k = 0; k < 9; k++) start + k * step]
                  .every((c) => after[c] == solution[c]);
          final want = <Sfx>[
            if (before.join() == after.join())
              ...[]
            else if (after[cell] != solution[cell])
              Sfx.wrong
            else if (after.join() == solution.join())
              Sfx.complete
            else if (full(row, 1) || full(col, 9))
              Sfx.line
            else
              Sfx.number,
          ];
          see('스도쿠', '${before.join()} $cell $d', sound.take(), want);
        }

        final cells = [
          for (var i = 0; i < 81; i++)
            if (!e.isGiven(i)) i,
        ]..shuffle(r);
        for (final c in cells) {
          if (r.nextBool()) await press(c, solution[c] % 9 + 1);
          await press(c, solution[c]);
        }
        see('스도쿠', '다 풀고 끝남 $seed', p.isOver, isTrue);
        await t.pump(const Duration(seconds: 1));
        await unmount(t);
      }
    });

    testWidgets('지뢰 찾기', (t) async {
      for (var seed = 0; seed < 14; seed++) {
        final sound = await openGame(
          t,
          GameId.mines,
          page: (l) => MinesPage(launch: l, random: Random(seed)),
        );
        await settleRoute(t);
        sound.take();
        final p = t.state<MinesPageState>(find.byType(MinesPage));
        final e = p.engine;
        final r = Random(seed + 9);
        List<String> look() => [
          for (var i = 0; i < e.cellCount; i++)
            e.isOpen(i) ? 'o' : (e.isFlagged(i) ? 'f' : 'c'),
        ];
        int count(List<String> s, String c) => s.where((v) => v == c).length;
        for (var k = 0; k < 160 && !e.isOver; k++) {
          var i = r.nextInt(e.cellCount);
          final long = r.nextInt(3) == 0;
          e.setFlagMode(r.nextInt(4) == 0);
          // 반은 끝까지 가도록 지뢰를 피하고, 나머지는 가끔 밟는다.
          final digs = long == e.flagMode;
          if (digs && e.isMine(i) && (seed.isEven || r.nextInt(6) != 0)) {
            i = (i + 1) % e.cellCount;
            if (e.isMine(i)) continue;
          }
          final before = look();
          long ? p.longPressCell(i) : p.tapCell(i);
          final after = look();
          final want = <Sfx>[
            if (e.status == MinesStatus.won)
              Sfx.complete
            else if (e.status == MinesStatus.lost)
              Sfx.mine
            else if (count(after, 'o') > count(before, 'o'))
              Sfx.open
            else if (count(after, 'f') != count(before, 'f'))
              Sfx.flag,
          ];
          see(
            '지뢰 찾기',
            '$seed ${before.join()} $i $long ${e.flagMode}',
            sound.take(),
            want,
          );
        }
        await t.pump(const Duration(seconds: 1));
        await unmount(t);
      }
    });

    testWidgets('솔리테어', (t) async {
      for (var seed = 0; seed < 4; seed++) {
        final sound = await openGame(
          t,
          GameId.solitaire,
          page: (l) => SolitairePage(launch: l, random: Random(seed)),
        );
        await settleRoute(t);
        see('솔리테어', '여는 소리 $seed', sound.take(), [Sfx.tap, Sfx.shuffle]);
        final p = t.state<SolitairePageState>(find.byType(SolitairePage));
        final r = Random(seed);
        String look() => [
          for (var k = 0; k < SolitaireEngine.pileCount; k++)
            p.engine.pileCards(k).join('.'),
        ].join('/');
        for (var i = 0; i < 160 && !p.isOver; i++) {
          final before = look();
          final pile = r.nextInt(SolitaireEngine.pileCount);
          final cards = p.engine.pileCards(pile);
          final String op;
          final Sfx sfx;
          if (i % 32 == 31 && p.engine.canUndo) {
            op = '되돌리기';
            sfx = Sfx.back;
            await t.pump();
            await t.tap(find.text('되돌리기'));
          } else if (pile == SolitaireEngine.stock || cards.isEmpty) {
            op = '덱';
            sfx = Sfx.deal;
            p.drawStock();
          } else {
            final at = max(0, cards.length - 1 - r.nextInt(3));
            op = '$pile:$at';
            sfx = Sfx.card;
            p.tapCard(pile, at);
          }
          see('솔리테어', '$before $op', sound.take(), [
            if (look() != before) sfx,
            if (p.engine.isWon) Sfx.complete,
          ]);
        }
        await t.pump(const Duration(seconds: 1));
        await unmount(t);
      }
    });

    testWidgets('블록 내리기', (t) async {
      for (var seed = 0; seed < 4; seed++) {
        final sound = await openGame(
          t,
          GameId.blocks,
          page: (l) => BlocksPage(launch: l, random: Random(seed)),
        );
        await settleRoute(t);
        sound.take();
        final p = t.state<BlocksPageState>(find.byType(BlocksPage));
        final r = Random(seed);
        for (var i = 0; i < 220 && !p.isOver; i++) {
          final e = p.engine;
          final a = BlocksAction.values[r.nextInt(BlocksAction.values.length)];
          final board = jsonEncode(e.toJson());
          final locks = e.lockCount, lines = e.lines, turn = e.rotation;
          p.act(a);
          see('블록 내리기', '$board ${a.name}', sound.take(), [
            if (e.lockCount == locks && e.rotation != turn) Sfx.rotate,
            if (e.lockCount != locks && !e.isOver)
              e.lines > lines ? Sfx.clear : Sfx.land,
          ]);
          // 저절로 떨어지는 동안: 바닥에 닿은 순간에만.
          if (p.isOver) break;
          final n = e.lockCount, l = e.lines;
          await t.pump(const Duration(milliseconds: 50));
          expect(sound.take(), [
            if (e.lockCount != n && !e.isOver)
              e.lines > l ? Sfx.clear : Sfx.land,
            if (p.isOver) Sfx.fail,
          ]);
        }
        if (p.isOver) {
          await t.pump();
          sound.take();
        } else {
          while (!p.isOver) {
            p.act(BlocksAction.hardDrop);
          }
          sound.take();
          await t.pump();
          see('블록 내리기', '끝나는 소리 $seed', sound.take(), [Sfx.fail]);
        }
        await t.pump(const Duration(seconds: 1));
        await unmount(t);
      }
    });

    testWidgets('오목', (t) async {
      for (var seed = 0; seed < 6; seed++) {
        final sound = await openGame(
          t,
          GameId.omok,
          page: (l) => OmokPage(
            launch: l,
            // 백은 앞에서부터, 흑은 아래에서 아무 데나 두거나 줄을 잇는다.
            chooseMove: (e, _, _) => [
              for (var i = 0; i < 225; i++)
                if (e.at(i) == Stone.none && (seed.isEven || i % 2 == 0)) i,
            ].first,
          ),
        );
        await settleRoute(t);
        sound.take();
        final p = t.state<OmokPageState>(find.byType(OmokPage));
        final r = Random(seed);
        for (var i = 0; i < 40 && !p.isOver; i++) {
          final free = [
            for (var k = 120; k < 225; k++)
              if (p.engine.at(k) == Stone.none) k,
          ];
          p.tapPoint(
            seed % 3 == 0 ? free.first : free[r.nextInt(free.length)],
            direct: true,
          );
          List<Sfx> want() => [
            Sfx.stone,
            if (p.engine.status == OmokStatus.blackWon) Sfx.complete,
            if (p.engine.status == OmokStatus.whiteWon) Sfx.fail,
          ];
          see('오목', '흑 $seed/$i ${p.engine.moves}', sound.take(), want());
          if (p.isOver) break;
          await t.pump(omokThinkDelay);
          see('오목', '백 $seed/$i ${p.engine.moves}', sound.take(), want());
        }
        see('오목', '끝남 $seed', p.isOver, isTrue);
        await t.pump(const Duration(seconds: 1));
        await unmount(t);
      }
    });

    testWidgets('비행기 슈팅: 같은 씨앗의 다른 엔진이 낸 일과 소리가 같다', (t) async {
      const sounds = {
        ShooterEvent.item: Sfx.power,
        ShooterEvent.bomb: Sfx.bomb,
        ShooterEvent.hit: Sfx.foe,
        ShooterEvent.hurt: Sfx.hurt,
        ShooterEvent.stageUp: Sfx.complete,
      };
      final heard = <Sfx>{};
      for (var seed = 0; seed < 6; seed++) {
        final sound = await openGame(
          t,
          GameId.shooter,
          page: (l) => ShooterPage(launch: l, random: Random(seed)),
        );
        await t.pump();
        final p = t.state<ShooterPageState>(find.byType(ShooterPage));
        final twin = ShooterEngine(random: Random(seed));
        final bot = ShooterBot(twin, slip: 40.0 * seed, seed: seed);
        await t.pump();
        sound.take();
        for (var i = 0; i < 3200 && !p.isOver; i++) {
          // 봇은 쌍둥이를 몰고, 화면의 비행기를 똑같이 옮긴다.
          final x = twin.x, y = twin.y;
          // 봇이 잘 쓰지 않는 폭탄은 가끔 직접 터뜨린다.
          if (i % 900 == 300) twin.bomb();
          bot.tick(16);
          final events = twin.takeEvents();
          if (events.contains(ShooterEvent.bomb)) p.bomb();
          p.engine.moveBy(twin.x - x, twin.y - y);
          await t.pump(const Duration(milliseconds: 16));
          final want = [
            for (final v in events) ?sounds[v],
            if (twin.isOver) Sfx.fail,
          ];
          final got = sound.take();
          expect(got, want, reason: '$seed/$i');
          heard.addAll(got);
          if (events.isNotEmpty) see('비행기 슈팅: 소리가 난 장', '$seed/$i', got, want);
          if (i % 40 == 0) {
            see(
              '비행기 슈팅: 쌍둥이와 같은 판',
              '$seed/$i',
              jsonEncode(p.engine.toJson()),
              jsonEncode(twin.toJson()),
            );
          }
        }
        await t.pump(const Duration(seconds: 1));
        await unmount(t);
      }
      for (final s in [Sfx.foe, Sfx.hurt, Sfx.bomb, Sfx.power]) {
        see('비행기 슈팅: 들어 본 소리', s.name, heard.contains(s), isTrue);
      }
    });
  });

  group('마지막 게임', () {
    testWidgets('스테이지 × 바퀴 × 신호, 잡힘과 문', (t) async {
      for (final id in StageId.values) {
        for (var lap = 1; lap <= finaleLaps; lap++) {
          for (final end in [StageStatus.cleared, StageStatus.failed]) {
            final sound = await openGame(
              t,
              GameId.finale,
              resume: true,
              page: (l) => FinalePage(launch: l, random: Random(lap)),
              storage: MemoryStorage({'save.finale': finaleSave(id, lap)}),
            );
            await t.pump();
            final p = t.state<FinalePageState>(find.byType(FinalePage));
            expect((p.stage.id, p.stage.lap), (id, lap));
            sound.take();
            if (end == StageStatus.failed) {
              for (final c in StageCue.values) {
                p.stage.cue(c);
                await t.pump(const Duration(milliseconds: 1));
                see('마지막 게임: 신호', '${id.name} $lap ${c.name}', sound.take(), [
                  ?cueSound(id, c),
                ]);
              }
              p.stage
                ..time = graceSeconds + 1
                ..cue(StageCue.values[lap % StageCue.values.length])
                ..fail();
            } else {
              p.stage
                ..cue(StageCue.values[lap % StageCue.values.length])
                ..clear();
            }
            await t.pump(const Duration(milliseconds: 1));
            see('마지막 게임: 끝나는 소리', '${id.name} $lap ${end.name}', sound.take(), [
              end == StageStatus.failed
                  ? Sfx.caught
                  : (id == StageId.last ? Sfx.complete : Sfx.door),
            ]);
            for (var i = 0; i < 6; i++) {
              await t.pump(const Duration(milliseconds: 60));
            }
            see(
              '마지막 게임: 끝난 뒤 조용',
              '${id.name} $lap ${end.name}',
              sound.take(),
              isEmpty,
            );
            see(
              '마지막 게임: 음악은 이어짐',
              '${id.name} $lap ${end.name}',
              (sound.isPlaying, sound.started.length),
              (true, 1),
            );
            await unmount(t);
          }
        }
      }
    });
  });

  group('진짜 화면의 음악', () {
    testWidgets('여덟 게임 × 멈춤·규칙·가려짐·새 게임·나가기', (t) async {
      for (final id in GameId.values) {
        final sound = await openGame(t, id);
        await settleRoute(t);
        void check(String what, bool playing) =>
            see('화면의 음악', '${id.name} $what', sound.isPlaying, playing);
        final life = t.binding.handleAppLifecycleStateChanged;
        check('열림', true);
        await t.tap(find.byTooltip('규칙 보기'));
        await settleRoute(t);
        check('규칙 시트', true);
        await t.tap(find.text('알겠어요'));
        await settleRoute(t);
        check('규칙 닫음', true);
        life(AppLifecycleState.inactive);
        await t.pump();
        check('잠깐 가려짐', false);
        life(AppLifecycleState.hidden);
        life(AppLifecycleState.paused);
        life(AppLifecycleState.hidden);
        life(AppLifecycleState.inactive);
        life(AppLifecycleState.resumed);
        await settleRoute(t);
        final sheet = find.text('계속하기').evaluate().isNotEmpty;
        check('다른 앱에서 돌아옴', !sheet);
        if (!sheet) {
          await t.tap(find.byTooltip('멈춤'));
          await settleRoute(t);
        }
        check('멈춤 시트', false);
        life(AppLifecycleState.inactive);
        life(AppLifecycleState.resumed);
        await settleRoute(t);
        check('멈춤 시트에서 가려졌다 돌아옴', false);
        await t.tap(find.text('새 게임'));
        await settleRoute(t);
        if (id.hasDifficulty) {
          await t.tap(find.text('시작하기'));
          await settleRoute(t);
        }
        check('새 게임', true);
        see('화면의 음악', '${id.name} 새 게임은 곡을 다시 틀지 않음', sound.started, [
          hasLength(greaterThan(0)),
        ]);
        await t.tap(find.byTooltip('뒤로'));
        await t.pump();
        check('뒤로 누르자마자', false);
        await settleRoute(t);
        see('화면의 음악', '${id.name} 나감', sound.music.last, 'stop');
        await unmount(t);
      }
    });

    testWidgets('같은 게임을 빠르게 들락날락해도 곡은 하나', (t) async {
      for (final id in GameId.values.where((g) => !g.hasDifficulty)) {
        final sound = await openGame(t, id);
        for (var i = 0; i < 4; i++) {
          await t.pump(Duration(milliseconds: 60 + i * 50));
          await t.pump(const Duration(milliseconds: 400));
          await t.binding.handlePopRoute();
          await t.pump();
          see('들락날락', '${id.name} $i 나감', sound.isPlaying, isFalse);
          await t.pump(const Duration(milliseconds: 500));
          await t.tap(find.byKey(ValueKey('home-start-${id.name}')));
          await t.pump();
          await t.pump(const Duration(milliseconds: 16));
          final starts = sound.music.where((m) => m == 'start').length;
          final stops = sound.music.where((m) => m == 'stop').length;
          see('들락날락', '${id.name} $i 겹치지 않음', starts - stops, 1);
          if (find.byTooltip('멈춤').evaluate().isEmpty) continue;
          await t.pump(const Duration(milliseconds: 600));
          if (find.text('계속하기').evaluate().isNotEmpty) {
            see('들락날락', '${id.name} $i 이어 하면 멈춤', sound.isPlaying, isFalse);
            await t.tap(find.text('계속하기'));
            await settleRoute(t);
          }
        }
        await unmount(t);
      }
    });
  });

  group('소리 파일과 휴대폰 쪽 코드', () {
    test('효과음 파일의 꼴과 크기', () {
      for (final s in Sfx.values) {
        final b = File(s.asset).readAsBytesSync();
        final d = ByteData.sublistView(b);
        String tag(int at) => ascii.decode(b.sublist(at, at + 4));
        void check(String what, Object? a, Object? m) =>
            see('효과음 파일', '${s.name} $what', a, m);
        check('RIFF', (tag(0), tag(8), tag(12)), ('RIFF', 'WAVE', 'fmt '));
        check('길이 적힌 값', d.getUint32(4, Endian.little), b.length - 8);
        check('압축하지 않음', d.getUint16(20, Endian.little), 1);
        check('모노', d.getUint16(22, Endian.little), 1);
        check('44.1kHz', d.getUint32(24, Endian.little), 44100);
        check('16비트', d.getUint16(34, Endian.little), 16);
        var at = 12;
        while (tag(at) != 'data') {
          at += 8 + d.getUint32(at + 4, Endian.little);
        }
        final size = d.getUint32(at + 4, Endian.little);
        check('소리 자료가 끝까지 있음', at + 8 + size, b.length);
        // SoundPool은 푼 소리 하나를 1MB까지만 담는다.
        check('1MB 아래', size, lessThan(1024 * 1024));
        final wave = [
          for (var i = at + 8; i + 1 < b.length; i += 2)
            d.getInt16(i, Endian.little).abs(),
        ];
        final peak = wave.reduce(max);
        check('들릴 만큼 큼', peak, greaterThan(3000));
        check('찢어지지 않음', peak, lessThan(32767));
        final first = wave.indexWhere((v) => v > peak * 0.02);
        check('5ms 안에 시작', first, lessThan(221));
        check(
          '툭 끊기지 않고 끝남',
          wave.sublist(wave.length - 20).reduce(max),
          lessThan(peak * 0.25),
        );
      }
    });

    test('음악 파일의 꼴', () {
      for (final m in Track.values) {
        final b = File(m.asset).readAsBytesSync();
        final text = latin1.decode(b);
        void check(String what, Object? a, Object? w) =>
            see('음악 파일', '${m.name} $what', a, w);
        check('m4a', text.substring(4, 8), 'ftyp');
        final moov = text.indexOf('moov');
        check('목차가 앞에 있음', moov, inExclusiveRange(0, text.indexOf('mdat')));
        check('아이폰이 아는 AAC', text.contains('mp4a'), isTrue);
        final h = ByteData.sublistView(b, text.indexOf('mvhd') + 4);
        final seconds = h.getUint32(16) / h.getUint32(12);
        check('1~6분', seconds, inInclusiveRange(60, 360));
        check('5MB 아래', b.length, lessThan(5 * 1024 * 1024));
      }
    });

    test('Dart가 부르는 이름과 값을 두 휴대폰이 모두 안다', () async {
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = DeviceSoundPlayer.defaultChannel;
      messenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final p = DeviceSoundPlayer()
        ..prepare()
        ..startMusic(GameMusic.quiet)
        ..pauseMusic()
        ..resumeMusic()
        ..stopMusic();
      Sfx.values.forEach(p.play);
      await Future<void>.delayed(Duration.zero);
      final native = {
        'Swift': File('ios/Runner/GameSound.swift').readAsStringSync(),
        'Kotlin': File('android/app/src/main/kotlin/app/mie/game/GameSound.kt')
            .readAsStringSync(),
      };
      final names = (calls.first.arguments as Map)['sounds'] as Map;
      for (final n in native.entries) {
        see('이름 맞춤', '${n.key} 통로', n.value.contains(channel.name), isTrue);
        for (final c in calls) {
          see(
            '이름 맞춤',
            '${n.key} ${c.method}',
            n.value.contains('"${c.method}"'),
            isTrue,
          );
          for (final k in ((c.arguments as Map?) ?? {}).keys) {
            see(
              '이름 맞춤',
              '${n.key} ${c.method}.$k',
              n.value.contains('"$k"'),
              isTrue,
            );
          }
        }
      }
      for (final c in calls.where((c) => c.method == 'play')) {
        final a = c.arguments as Map;
        see('이름 맞춤', '준비한 소리 ${a['name']}', names[a['name']], isNotNull);
        // Kotlin은 Double로 읽는다. 정수로 가면 ClassCastException.
        see('이름 맞춤', '크기 ${a['name']}', a['volume'], isA<double>());
      }
    });
  });

  // 검정이 찾아 고친 문제. 다시 생기지 않는지 본다.
  group('찾은 문제', () {
    testWidgets('A. 스도쿠: 같은 숫자를 또 눌러 지울 때는 숫자 넣는 소리가 아니다', (t) async {
      final sound = await openGame(
        t,
        GameId.sudoku,
        page: (l) =>
            SudokuPage(launch: l, generate: fixedGenerator(knownSudoku)),
      );
      await settleRoute(t);
      final p = t.state<SudokuPageState>(find.byType(SudokuPage));
      p.engine.select(2);
      await t.sendKeyEvent(LogicalKeyboardKey.digit4);
      sound.take();
      await t.sendKeyEvent(LogicalKeyboardKey.digit4);
      expect(p.engine.valueAt(2), 0);
      expect(sound.take(), isNot(contains(Sfx.number)));
      await unmount(t);
    });

    testWidgets('B. 마지막 게임: 한 장에 같은 신호가 여럿이어도 소리는 한 번', (t) async {
      final sound = await openGame(
        t,
        GameId.finale,
        resume: true,
        storage: MemoryStorage({'save.finale': finaleSave(StageId.omok, 1)}),
      );
      await t.pump();
      sound.take();
      t.state<FinalePageState>(find.byType(FinalePage)).stage
        ..cue(StageCue.success)
        ..cue(StageCue.success);
      await t.pump(const Duration(milliseconds: 1));
      expect(sound.take(), [Sfx.stone]);
      await unmount(t);
    });

    testWidgets('C. 멈춤 → 새 게임 → 난이도 시트: 아직 멈춘 판이라 음악도 조용하다', (t) async {
      final sound = await openGame(t, GameId.sudoku);
      await settleRoute(t);
      await t.tap(find.byTooltip('멈춤'));
      await settleRoute(t);
      await t.tap(find.text('새 게임'));
      await settleRoute(t);
      expect(find.text('시작하기'), findsOneWidget);
      expect(sound.isPlaying, isFalse);
      await unmount(t);
    });

    testWidgets('D. 메뉴 버튼은 누를 때마다 버튼 소리가 한 번 난다', (t) async {
      final sound = await openGame(t, GameId.sudoku);
      await settleRoute(t);
      sound.take();
      Future<void> press(Finder f) async {
        await t.tap(f);
        await settleRoute(t);
        expect(sound.take(), [Sfx.tap], reason: '$f');
      }

      await press(find.byTooltip('멈춤'));
      await press(find.text('계속하기'));
      await press(find.byTooltip('멈춤'));
      await press(find.text('새 게임'));
      await press(find.text('어려움'));
      await press(find.text('시작하기'));
      await press(find.byTooltip('뒤로'));
      await unmount(t);
    });
  });

  test('센 확인은 3,000가지가 넘는다', () {
    final total = views.values.fold(0, (a, b) => a + b.length);
    // ignore: avoid_print
    print(
      'M9 확인 수: $total\n'
      '${views.entries.map((e) => '  ${e.key}: ${e.value.length}').join('\n')}',
    );
    expect(total, greaterThanOrEqualTo(3000));
  });
}
