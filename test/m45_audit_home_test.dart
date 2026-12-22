// M4.5 검정에서 찾은 문제의 회귀 테스트(새 첫 화면: 키보드 포커스·화면 읽기).
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/screens/settings_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_game.dart';
import 'support/harness.dart';

/// 지금 키보드 포커스가 들어 있는 `home-…` 키(없으면 null).
String? _focusedHomeKey() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return null;
  String? found;
  context.visitAncestorElements((e) {
    final key = e.widget.key;
    if (key is ValueKey && '${key.value}'.startsWith('home-')) {
      found = '${key.value}';
      return false;
    }
    return true;
  });
  return found;
}

/// Tab을 눌러 [key]에 포커스가 갈 때까지 옮긴다(최대 [max]번).
Future<void> _tabTo(WidgetTester tester, String key, {int max = 8}) async {
  for (var i = 0; i < max; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    if (_focusedHomeKey() == key) return;
  }
  fail('$key 에 포커스가 가지 않았어요');
}

/// 홈 페이지 넘기기 영역 아래 시맨틱 라벨 전부.
List<String> _labels(WidgetTester tester) {
  final out = <String>[];
  void visit(SemanticsNode node) {
    out.add(node.label);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(find.byKey(const ValueKey('home-pager'))));
  return out;
}

void main() {
  group('키보드 포커스', () {
    for (final (name, key) in [
      ('Enter', LogicalKeyboardKey.enter),
      ('Space', LogicalKeyboardKey.space),
    ]) {
      testWidgets('설정 아이콘에 포커스가 있을 때 $name → 설정이 열리고 게임은 안 열림', (tester) async {
        final fakes = FakeGames();
        await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
        await showHomeGame(tester, GameId.blocks);
        await _tabTo(tester, 'home-settings');
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(fakes.launches, isEmpty);
        expect(find.byType(SettingsPage), findsOneWidget);
        await unmount(tester);
      });
    }

    testWidgets('Tab은 지금 페이지의 START에만 간다(옆 페이지의 안 보이는 START 금지)', (
      tester,
    ) async {
      await pumpGameApp(tester, storage: MemoryStorage(), games: gameRegistry);
      // 가운데 페이지: 옆 페이지 둘 다 미리 만들어져 있다.
      await showHomeGame(tester, GameId.mines);
      final seen = <String>{};
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final k = _focusedHomeKey();
        if (k != null && k.startsWith('home-start-')) seen.add(k);
        // 포커스가 움직여도 페이지는 그대로.
        expect(currentHomeGame(tester), GameId.mines);
      }
      expect(seen, {'home-start-mines'});
      await unmount(tester);
    });

    testWidgets('START에 포커스가 있을 때 → 로 넘기면 포커스가 새 페이지 START로, Enter로 그 게임', (
      tester,
    ) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await _tabTo(tester, 'home-start-sudoku');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      expect(_focusedHomeKey(), 'home-start-blocks');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.sudoku);
      expect(_focusedHomeKey(), 'home-start-sudoku');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      // 스도쿠(난이도 게임) → 05 시트 하나.
      expect(find.text('난이도를 골라요'), findsOneWidget);
      expect(fakes.launches, isEmpty);
      await unmount(tester);
    });

    testWidgets('게임에서 돌아온 뒤에도 → 키와 Enter가 된다', (tester) async {
      final fakes = FakeGames();
      await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
      await tapHomeStart(tester, GameId.blocks);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.blocks);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(currentHomeGame(tester), GameId.sudoku);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(fakes.launches, hasLength(2));
      await unmount(tester);
    });
  });

  testWidgets('기록이 없을 때 빈 요약 자리는 화면 읽기에 빈 칸으로 잡히지 않는다', (tester) async {
    final handle = tester.ensureSemantics();
    final fakes = FakeGames();
    await pumpGameApp(tester, storage: MemoryStorage(), games: fakes.both);
    final labels = _labels(tester);
    expect(labels.where((l) => l.isNotEmpty && l.trim().isEmpty), isEmpty);
    expect(labels, isNot(contains(' ')));
    handle.dispose();
    await unmount(tester);
  });
}
