// M5 검정: 저장 호환·손상 저장 매트릭스.
//
// test/fixtures/m45_storage.json 은 M4.5(main, 3476dcc) 코드가 실제로 쓴 값이다.
// - save.* 6개·home: M4.5 코드로 Linux 앱을 띄워 all_games_flow_test 를 돌린 뒤
//   shared_preferences.json 을 그대로 옮김('flutter.' 앞머리만 뗌).
// - records.* 6개·settings: M4.5 코드의 RecordsStore.submit·GameSettings 로 씀.
// 게임 엔진·페이지의 저장 코드는 처음 만든 단계(M1~M4) 뒤로 바뀌지 않았다
// (git log 로 확인) — 그래서 이 값은 M1~M4 코드가 쓴 저장과 같은 형식이다.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/records.dart';
import 'package:game/src/core/save_store.dart';
import 'package:game/src/core/settings.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_engine.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:game/src/games/merge/merge_engine.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:game/src/games/mines/mines_engine.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/omok/omok_page.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';
import 'package:game/src/games/solitaire/solitaire_page.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';
import 'package:game/src/games/sudoku/sudoku_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

Map<String, String> _fixture() => {
  for (final e in (jsonDecode(
    File('test/fixtures/m45_storage.json').readAsStringSync(),
  ) as Map<String, Object?>).entries)
    e.key: e.value! as String,
};

/// M5까지 있던 게임 6개.
final List<GameId> _oldGames = [
  for (final id in GameId.values)
    if (id != GameId.shooter && id != GameId.finale) id,
];

Map<String, Object?> _stateOf(Map<String, String> f, GameId id) =>
    (jsonDecode(f['save.${id.name}']!) as Map<String, Object?>)['state']!
        as Map<String, Object?>;

/// 페이지가 부르는 것과 같은 엔진 되살리기. 엔진의 toJson 을 돌려준다(실패면 null).
Map<String, Object?>? _restore(GameId id, Object? state, Difficulty? d) {
  final r = Random(1);
  return switch (id) {
    GameId.sudoku => SudokuEngine.fromJson(state)?.toJson(),
    GameId.blocks => BlocksEngine.fromJson(state, random: r)?.toJson(),
    GameId.mines => MinesEngine.fromJson(
      state,
      difficulty: d ?? Difficulty.easy,
      random: r,
    )?.toJson(),
    GameId.merge => MergeEngine.fromJson(state, random: r)?.toJson(),
    GameId.solitaire => SolitaireEngine.fromJson(state)?.toJson(),
    GameId.omok => OmokEngine.fromJson(state)?.toJson(),
    // 비행기 슈팅(M7)과 마지막 게임(M6)은 이 옛 저장에 없다.
    GameId.shooter || GameId.finale => throw StateError('옛 저장에 없음'),
  };
}

/// 지금 열린 게임 페이지 엔진의 toJson.
Map<String, Object?> _pageState(WidgetTester tester, GameId id) => switch (id) {
  GameId.sudoku =>
    tester.state<SudokuPageState>(find.byType(SudokuPage)).engine.toJson(),
  GameId.blocks =>
    tester.state<BlocksPageState>(find.byType(BlocksPage)).engine.toJson(),
  GameId.mines =>
    tester.state<MinesPageState>(find.byType(MinesPage)).engine.toJson(),
  GameId.merge =>
    tester.state<MergePageState>(find.byType(MergePage)).engine.toJson(),
  GameId.solitaire =>
    tester
        .state<SolitairePageState>(find.byType(SolitairePage))
        .engine
        .toJson(),
  GameId.omok =>
    tester.state<OmokPageState>(find.byType(OmokPage)).engine.toJson(),
  GameId.shooter || GameId.finale => throw StateError('옛 저장에 없음'),
};

/// 이상한 값 모음(타입 틀림·범위 밖·빈 것).
const List<Object?> _bad = [
  null,
  'x',
  -1,
  999999999,
  1.5,
  true,
  <Object?>[],
  <String, Object?>{},
];

/// 상태 하나를 여러 가지로 망가뜨린 것들(키 빼기, 값 바꾸기, 목록 첫 칸 바꾸기, 글자 자르기).
List<(String, Map<String, Object?>)> _mutations(Map<String, Object?> state) {
  final out = <(String, Map<String, Object?>)>[];
  for (final key in state.keys) {
    out.add(('$key 빠짐', {...state}..remove(key)));
    for (final b in _bad) {
      out.add(('$key=$b', {...state, key: b}));
    }
    final v = state[key];
    if (v is List && v.isNotEmpty) {
      for (final b in _bad) {
        out.add((
          '$key[0]=$b',
          {
            ...state,
            key: [b, ...v.skip(1)],
          },
        ));
      }
      out.add(('$key 하나 짧음', {...state, key: v.sublist(1)}));
      out.add((
        '$key 하나 김',
        {
          ...state,
          key: [...v, v.first],
        },
      ));
    }
    if (v is String && v.isNotEmpty) {
      out.add(('$key 글자 짧음', {...state, key: v.substring(1)}));
      out.add(('$key 글자 김', {...state, key: '${v}0'}));
      out.add(('$key 글자 이상', {...state, key: '?${v.substring(1)}'}));
    }
  }
  return out;
}

void main() {
  final fixture = _fixture();

  group('M4.5 코드가 쓴 저장을 M5 코드가 읽는다', () {
    test('저장 6개: 봉투·엔진 모두 읽히고 toJson 이 같다(왕복)', () {
      final store = SaveStore(MemoryStorage(fixture));
      for (final id in _oldGames) {
        final save = store.load(id);
        expect(save, isNotNull, reason: id.name);
        final again = _restore(id, save!.state, save.difficulty);
        expect(again, isNotNull, reason: id.name);
        expect(jsonEncode(again), jsonEncode(save.state), reason: id.name);
      }
    });

    test('기록 6개와 설정이 그대로 읽힌다', () {
      final storage = MemoryStorage(fixture);
      final records = RecordsStore(storage);
      expect(records.of(GameId.sudoku).buckets['easy']!.bestMs, 120000);
      expect(records.of(GameId.sudoku).buckets['normal']!.wins, 1);
      expect(records.of(GameId.blocks).buckets['all']!.bestScore, 1240);
      expect(records.of(GameId.mines).buckets['hard']!.losses, 1);
      expect(records.of(GameId.merge).buckets['all']!.bestTile, 256);
      expect(records.of(GameId.solitaire).buckets['all']!.fewestMoves, 120);
      expect(records.of(GameId.omok).buckets['hard']!.losses, 1);
      final settings = GameSettings(storage);
      expect(settings.sound, isFalse);
      expect(settings.haptics, isFalse);
    });

    testWidgets('앱: 처음 페이지 = 가장 최근 저장(스도쿠), 6게임 모두 START 가 같은 판으로 이어짐', (
      tester,
    ) async {
      final storage = MemoryStorage(fixture);
      await pumpGameApp(tester, storage: storage);
      expect(currentHomeGame(tester), GameId.sudoku);
      for (final id in _oldGames) {
        final saved = _stateOf(fixture, id);
        await tapHomeResume(tester, id, settle: id != GameId.blocks);
        if (id == GameId.blocks) {
          for (var i = 0; i < 30; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
        expect(tester.takeException(), isNull, reason: id.name);
        // 난이도 시트(05) 없이 바로 게임 화면.
        expect(find.text('시작하기'), findsNothing, reason: id.name);
        final now = _pageState(tester, id);
        if (id == GameId.blocks) {
          // 블록은 다시 들어오면 멈춤 시트(시간·조각 그대로).
          expect(now['grid'], saved['grid']);
          expect(now['score'], saved['score']);
          await tester.tap(find.text('처음으로'));
        } else {
          expect(jsonEncode(now), jsonEncode(saved), reason: id.name);
          await tester.tap(find.byTooltip('뒤로'));
        }
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('home-pager')),
          findsOneWidget,
          reason: id.name,
        );
        expect(storage.values['save.${id.name}'], isNotNull, reason: id.name);
      }
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  group('손상된 엔진 상태: 죽지 않고, 되살리면 다시 저장해도 같은 값', () {
    for (final id in _oldGames) {
      test(id.name, () {
        final state = _stateOf(fixture, id);
        final d = SaveStore(MemoryStorage(fixture)).load(id)!.difficulty;
        var cases = 0, rejected = 0;
        for (final (what, bad) in _mutations(state)) {
          cases++;
          Map<String, Object?>? got;
          expect(
            () => got = _restore(id, bad, d),
            returnsNormally,
            reason: '${id.name} $what',
          );
          if (got == null) {
            rejected++;
            continue;
          }
          // 받아들였다면 그 결과는 다시 읽어도 같은 값이어야 한다(안정).
          final again = _restore(id, jsonDecode(jsonEncode(got)), d);
          expect(
            jsonEncode(again),
            jsonEncode(got),
            reason: '${id.name} $what',
          );
        }
        expect(cases, greaterThan(15), reason: id.name);
        expect(rejected, greaterThan(cases ~/ 2), reason: id.name);
      });
    }
  });

  group('손상된 저장으로 앱을 열어도 죽지 않는다(화면 수준)', () {
    for (final id in _oldGames) {
      testWidgets('${id.name}: 키마다 틀린 타입', (tester) async {
        final state = _stateOf(fixture, id);
        final envelope =
            jsonDecode(fixture['save.${id.name}']!) as Map<String, Object?>;
        for (final key in state.keys) {
          final storage = MemoryStorage({
            ...fixture,
            'save.${id.name}': jsonEncode({
              ...envelope,
              'state': {...state, key: 'x'},
            }),
          });
          await pumpGameApp(tester, storage: storage);
          await tapHomeStart(tester, id, settle: false);
          for (var i = 0; i < 30; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(tester.takeException(), isNull, reason: '${id.name}.$key');
          // 새 게임 쪽으로 갔다: 난이도 게임은 05 시트, 아니면 새 판 화면.
          final sheet = find.text('시작하기').evaluate().isNotEmpty;
          final page = find.byKey(const ValueKey('home-pager')).hitTestable();
          expect(
            sheet || page.evaluate().isEmpty,
            isTrue,
            reason: '${id.name}.$key',
          );
          // 남은 저장은 없거나 읽을 수 있는 것.
          final left = storage.values['save.${id.name}'];
          if (left != null) {
            final s = SavedGame.tryParse(left, id);
            expect(s, isNotNull, reason: '${id.name}.$key');
            expect(
              _restore(id, s!.state, s.difficulty),
              isNotNull,
              reason: '${id.name}.$key',
            );
          }
          await unmount(tester);
        }
      });
    }

    testWidgets('봉투 손상(버전·게임 이름·난이도·시간·JSON 아님): 홈이 뜨고 저장은 지워짐', (
      tester,
    ) async {
      final base = jsonDecode(fixture['save.mines']!) as Map<String, Object?>;
      final bads = <String>[
        jsonEncode({...base, 'v': 2}),
        jsonEncode({...base, 'v': '1'}),
        jsonEncode({...base, 'game': 'omok'}),
        jsonEncode({...base, 'difficulty': null}),
        jsonEncode({...base, 'difficulty': 'expert'}),
        jsonEncode({...base, 'elapsedMs': -5}),
        jsonEncode({...base, 'elapsedMs': 1.5}),
        jsonEncode({...base, 'savedAt': 'now'}),
        jsonEncode({...base, 'state': []}),
        '{"v":1',
        '[]',
        'null',
        '',
      ];
      for (final raw in bads) {
        final storage = MemoryStorage({...fixture, 'save.mines': raw});
        await pumpGameApp(tester, storage: storage);
        expect(tester.takeException(), isNull, reason: raw);
        await showHomeGame(tester, GameId.mines);
        expect(
          find.byKey(const ValueKey('home-resume-mines')),
          findsNothing,
          reason: raw,
        );
        expect(storage.values.containsKey('save.mines'), isFalse, reason: raw);
        // 다른 게임 저장은 그대로.
        expect(storage.values['save.omok'], fixture['save.omok']);
        await unmount(tester);
      }
    });
  });
}
