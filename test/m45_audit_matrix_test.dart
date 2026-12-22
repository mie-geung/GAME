// M4.5 검정 매트릭스: 처음 페이지 규칙을 따로 만든 기준(오라클)과 대조하고,
// START가 게임·저장·난이도 선택마다 맞는 시작 방법으로 이어지는지 모두 돌려 본다.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/app.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

/// 6개 진짜 id의 가벼운 게임 정보. 화면은 빈 Scaffold, 받은 시작 방법을 모은다.
List<GameInfo> _games(List<GameLaunch> launches, {GameId? disabled}) => [
  for (final base in gameRegistry)
    GameInfo(
      id: base.id,
      enabled: base.id != disabled,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) {
        launches.add(launch);
        return const Scaffold(body: SizedBox.expand());
      },
    ),
];

String _save(GameId id, int savedAt) => saveJson(
  id.name,
  difficulty: id.hasDifficulty ? 'normal' : null,
  savedAt: savedAt,
);

/// 처음 페이지 기준(화면 코드와 따로 씀): ① 켜진 게임의 올바른 저장 중
/// savedAt이 가장 큰 것(같으면 목록 앞) ② 기억이 켜진 게임 ③ 첫 게임.
GameId _oracle(
  List<GameId> enabled,
  Map<GameId, int?> validSaves,
  GameId? remembered,
) {
  GameId? best;
  var bestAt = -1;
  for (final id in enabled) {
    final at = validSaves[id];
    if (at == null) continue;
    if (best == null || at > bestAt) {
      best = id;
      bestAt = at;
    }
  }
  if (best != null) return best;
  if (remembered != null && enabled.contains(remembered)) return remembered;
  return enabled.first;
}

Future<void> _pump(
  WidgetTester tester,
  GameStorage storage,
  List<GameInfo> games,
  int n,
) async {
  await tester.pumpWidget(
    GameApp(
      key: ValueKey(n),
      storage: storage,
      games: games,
      locale: const Locale('ko'),
      versionLoader: () async => '1.0.0',
    ),
  );
  await tester.pumpAndSettle();
}

void _pop(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();

void main() {
  testWidgets('처음 페이지 규칙 × 600가지 무작위 저장·기억·꺼진 게임 = 기준과 같음', (tester) async {
    usePhoneSize(tester);
    final random = Random(45);
    // 기억 값: 올바른 6개 + 손상 7가지 + 없음.
    final homeValues = <String?, GameId?>{
      null: null,
      for (final id in GameId.values) jsonEncode({'v': 1, 'page': id.name}): id,
      jsonEncode({'v': 2, 'page': 'blocks'}): null,
      jsonEncode({'v': 1, 'page': 'chess'}): null,
      jsonEncode({'v': 1, 'page': 3}): null,
      jsonEncode({'page': 'blocks'}): null,
      '[1,2]': null,
      'not json': null,
      '7': null,
    };
    final homeKeys = homeValues.keys.toList();
    for (var n = 0; n < 600; n++) {
      final disabled = n.isEven
          ? null
          : GameId.values[random.nextInt(GameId.values.length)];
      final values = <String, String>{};
      final valid = <GameId, int?>{};
      for (final id in GameId.values) {
        switch (random.nextInt(4)) {
          case 0:
            break; // 저장 없음
          case 1:
            values['save.${id.name}'] = '{망가진 저장';
          default:
            // savedAt 1~4: 같은 시각(동점)도 자주 나온다.
            final at = 1 + random.nextInt(4);
            values['save.${id.name}'] = _save(id, at);
            valid[id] = at;
        }
      }
      final home = homeKeys[random.nextInt(homeKeys.length)];
      if (home != null) values['home'] = home;
      final launches = <GameLaunch>[];
      final games = _games(launches, disabled: disabled);
      await _pump(tester, MemoryStorage(values), games, n);
      final enabled = [
        for (final g in games)
          if (g.enabled) g.id,
      ];
      final want = _oracle(enabled, valid, homeValues[home]);
      expect(
        currentHomeGame(tester),
        want,
        reason: '#$n 꺼짐=$disabled 기억=$home 저장=$valid',
      );
      // 꺼진 게임은 페이지가 없다.
      if (disabled != null) {
        expect(
          find.byKey(ValueKey('home-page-${disabled.name}')),
          findsNothing,
        );
      }
      expect(launches, isEmpty);
      expect(tester.takeException(), isNull);
    }
    await unmount(tester);
  });

  group('START 매핑 × 게임 × 저장 × 난이도 선택', () {
    for (final id in GameId.values) {
      for (final saveState in const ['없음', '있음', '손상']) {
        final picks = id.hasDifficulty && saveState != '있음'
            ? const ['쉬움', '보통', '어려움', '닫기']
            : const ['-'];
        for (final pick in picks) {
          testWidgets('${id.name} · 저장 $saveState · $pick', (tester) async {
            usePhoneSize(tester);
            final launches = <GameLaunch>[];
            final storage = MemoryStorage({
              if (saveState == '있음') 'save.${id.name}': _save(id, 9),
              if (saveState == '손상') 'save.${id.name}': '{"v":1',
            });
            await _pump(tester, storage, _games(launches), 0);
            await showHomeGame(tester, id);
            final start = find.byKey(ValueKey('home-start-${id.name}'));
            // 빠르게 두 번 누른다 → 화면·시트는 하나.
            await tester.tap(start);
            await tester.tap(start, warnIfMissed: false);
            await tester.pumpAndSettle();
            if (saveState == '있음') {
              expect(launches.single, isA<ResumeGame>());
              expect((launches.single as ResumeGame).save.game, id);
            } else if (!id.hasDifficulty) {
              expect((launches.single as NewGame).difficulty, isNull);
            } else {
              expect(find.text('난이도를 골라요'), findsOneWidget);
              expect(launches, isEmpty);
              if (pick == '닫기') {
                await tester.tapAt(const Offset(10, 10)); // 시트 바깥
                await tester.pumpAndSettle();
                expect(find.text('난이도를 골라요'), findsNothing);
                expect(launches, isEmpty);
              } else {
                await tester.tap(find.text(pick));
                await tester.pumpAndSettle();
                await tester.tap(find.text('시작하기'));
                await tester.pumpAndSettle();
                final want = {
                  '쉬움': Difficulty.easy,
                  '보통': Difficulty.normal,
                  '어려움': Difficulty.hard,
                }[pick];
                expect((launches.single as NewGame).difficulty, want);
              }
            }
            // 손상된 저장은 지워졌다.
            if (saveState == '손상') {
              expect(storage.values.containsKey('save.${id.name}'), isFalse);
            }
            if (launches.isNotEmpty) {
              _pop(tester);
              await tester.pumpAndSettle();
            }
            // 돌아오면 같은 페이지, 문지기가 풀려 다시 누를 수 있다.
            expect(currentHomeGame(tester), id);
            final before = launches.length;
            await tester.tap(start);
            await tester.pumpAndSettle();
            if (find.text('난이도를 골라요').evaluate().isNotEmpty) {
              await tester.tap(find.text('시작하기'));
              await tester.pumpAndSettle();
            }
            expect(launches.length, before + 1);
            // 기억(home)은 START를 누른 게임.
            expect(jsonDecode(storage.values['home']!), {
              'v': 1,
              'page': id.name,
            });
            expect(tester.takeException(), isNull);
            await unmount(tester);
          });
        }
      }
    }
  });
}
