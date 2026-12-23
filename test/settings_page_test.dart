import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_game.dart';
import 'support/harness.dart';

Map<String, Object?> _b({
  int wins = 0,
  int losses = 0,
  int played = 1,
  int? bestMs,
  int? bestScore,
}) => {
  'wins': wins,
  'losses': losses,
  'draws': 0,
  'played': played,
  'bestMs': bestMs,
  'bestScore': bestScore,
};

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('기록과 설정'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('기록 요약을 보인다(Figma 02 글자)', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'records.sudoku': jsonEncode({
        'v': 1,
        'last': 'normal',
        'b': {
          'easy': _b(wins: 1, bestMs: 171000),
          'normal': _b(wins: 1, bestMs: 252000),
        },
      }),
      'records.blocks': jsonEncode({
        'v': 1,
        'b': {'all': _b(played: 4, bestScore: 12480)},
      }),
    });
    await pumpGameApp(tester, storage: storage, games: fakes.both);
    await _openSettings(tester);
    expect(find.text('기록과 설정'), findsOneWidget);
    expect(find.text('기록'), findsOneWidget);
    expect(find.text('쉬움 02:51 · 보통 04:12 · 어려움 —'), findsOneWidget);
    expect(find.text('최고 점수 12,480'), findsOneWidget);
    expect(
      find.text('광고, 가입, 데이터 수집이 없어요. 모든 기록은 이 휴대폰에만 있어요.'),
      findsOneWidget,
    );
    // 만든 사람이 이름을 적어 달라고 부탁한 곡이 있다.
    expect(find.textContaining('The Cynic Project'), findsOneWidget);
    expect(find.text('GAME 1.0 · MIE'), findsOneWidget);
  });

  testWidgets('기록이 없으면 —', (tester) async {
    final fakes = FakeGames();
    await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
    await _openSettings(tester);
    expect(find.text('쉬움 — · 보통 — · 어려움 —'), findsOneWidget);
    expect(find.text('최고 점수 —'), findsOneWidget);
  });

  testWidgets('켜진 게임이 없으면 기록 자리에 안내', (tester) async {
    await pumpGameApp(tester, storage: MemoryStorage(), games: const []);
    await _openSettings(tester);
    expect(find.text('게임을 준비하고 있어요.'), findsOneWidget);
  });

  testWidgets('효과음·음악·진동 토글이 저장된다', (tester) async {
    final storage = MemoryStorage();
    await pumpGameApp(tester, storage: storage);
    await _openSettings(tester);
    await tester.tap(find.text('효과음'));
    await tester.pumpAndSettle();
    var json = jsonDecode(storage.values['settings']!) as Map;
    expect(json['sound'], isFalse);
    expect(json['music'], isTrue);
    expect(json['haptics'], isTrue);
    await tester.tap(find.text('음악'));
    await tester.pumpAndSettle();
    json = jsonDecode(storage.values['settings']!) as Map;
    expect(json['music'], isFalse);
    expect(json['sound'], isFalse);
    await tester.tap(find.text('진동'));
    await tester.pumpAndSettle();
    json = jsonDecode(storage.values['settings']!) as Map;
    expect(json['haptics'], isFalse);
    // 스위치 줄은 토글 상태를 읽어 준다.
    expect(
      tester.getSemantics(find.text('효과음')),
      matchesSemantics(
        label: '효과음',
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
  });

  testWidgets('기록 지우기: 취소하면 남고, 지우면 기록만 사라진다', (tester) async {
    final fakes = FakeGames();
    final storage = MemoryStorage({
      'records.blocks': jsonEncode({
        'v': 1,
        'b': {'all': _b(bestScore: 500)},
      }),
      'save.blocks': saveJson('blocks'),
    });
    await pumpGameApp(tester, storage: storage, games: fakes.both);
    await _openSettings(tester);
    expect(find.text('최고 점수 500'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('clear-records')));
    await tester.pumpAndSettle();
    expect(find.text('기록을 지울까요?'), findsOneWidget);
    expect(find.text('모든 게임의 기록이 지워져요. 하던 게임은 남아요.'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(storage.values.containsKey('records.blocks'), isTrue);
    expect(find.text('최고 점수 500'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('clear-records')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지우기'));
    await tester.pumpAndSettle();
    expect(storage.values.containsKey('records.blocks'), isFalse);
    expect(storage.values.containsKey('save.blocks'), isTrue);
    expect(find.text('최고 점수 —'), findsOneWidget);
    expect(
      storage.values.keys.where(
        (k) => GameId.values.any((id) => k == 'records.${id.name}'),
      ),
      isEmpty,
    );
  });
}
