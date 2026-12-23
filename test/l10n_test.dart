import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

Map<String, Object?> _arb(String name) =>
    jsonDecode(File('lib/src/l10n/$name').readAsStringSync())
        as Map<String, Object?>;

/// 글자 안의 `{이름` 들. ICU의 `=1{` 같은 숫자 경우는 빼고 센다.
Set<String> _placeholders(String message) =>
    RegExp(r'\{([A-Za-z_]\w*)')
        .allMatches(message)
        .map((m) => m.group(1)!)
        .toSet();

void main() {
  final en = _arb('app_en.arb');
  final ko = _arb('app_ko.arb');
  Set<String> keys(Map<String, Object?> m) =>
      m.keys.where((k) => !k.startsWith('@')).toSet();

  test('영어·한국어 키가 같다', () {
    expect(keys(ko), keys(en));
  });

  test('플레이스홀더가 같다', () {
    for (final k in keys(en)) {
      final e = _placeholders(en[k]! as String);
      final k2 = _placeholders(ko[k]! as String);
      // ICU 복수형 단어(plural, other 등)는 빼고 비교한다.
      final words = {'plural', 'other', 'one', 'select'};
      expect(k2.difference(words), e.difference(words), reason: k);
    }
  });

  test('빈 글자가 없다', () {
    for (final k in keys(en)) {
      expect((en[k]! as String).trim(), isNotEmpty, reason: 'en $k');
      expect((ko[k]! as String).trim(), isNotEmpty, reason: 'ko $k');
    }
  });

  test('모든 게임의 이름·설명·규칙 세 줄이 모두 있다', () async {
    for (final locale in AppLocalizations.supportedLocales) {
      final l = await AppLocalizations.delegate.load(locale);
      for (final g in gameRegistry) {
        expect(g.name(l), isNotEmpty);
        expect(g.tagline(l), isNotEmpty);
        expect(g.rules(l), hasLength(3));
        for (final d in g.difficulties) {
          expect(g.difficultyHint(l, d), isNotEmpty, reason: '${g.id} $d');
        }
      }
    }
  });

  test('상표 이름을 쓰지 않는다', () {
    final all = [...en.values, ...ko.values].whereType<String>().join('\n');
    for (final banned in [
      'Tetris',
      '테트리스',
      '2048',
      'Minesweeper',
      '마인스위퍼',
      'Othello',
      '오델로',
    ]) {
      expect(all.contains(banned), isFalse, reason: banned);
    }
  });

  test('M4.5 검정: 홈은 더 이상 목록이 아니라서 "목록으로" 글이 없다(처음으로 / Home)', () {
    expect(ko['backToHome'], '처음으로');
    expect(en['backToHome'], 'Home');
    final all = [...en.values, ...ko.values].whereType<String>().join('\n');
    expect(all.contains('목록으로'), isFalse);
    expect(all.toLowerCase().contains('back to list'), isFalse);
  });

  testWidgets('한국어로 홈을 띄우면 START와 "Unknown 시작" 라벨', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpGameApp(tester, storage: MemoryStorage());
    expect(find.text('START'), findsWidgets);
    expect(find.bySemanticsLabel('Unknown 시작'), findsOneWidget);
    expect(find.bySemanticsLabel('8개 중 1번째 게임'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('영어로 홈을 띄우면 START와 "Start Unknown" 라벨', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpGameApp(
      tester,
      storage: MemoryStorage(),
      locale: const Locale('en'),
    );
    expect(find.text('START'), findsWidgets);
    expect(find.text('Unknown'), findsOneWidget);
    expect(find.bySemanticsLabel('Start Unknown'), findsOneWidget);
    expect(find.bySemanticsLabel('Game 1 of 8'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('영어로 빈 홈을 띄우면 안내 글', (tester) async {
    await pumpGameApp(
      tester,
      storage: MemoryStorage(),
      games: const [],
      locale: const Locale('en'),
    );
    expect(find.text('Games are on the way.'), findsOneWidget);
    expect(find.text('START'), findsNothing);
  });
}
