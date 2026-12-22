import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 코드 규칙을 빠르게 확인하는 정적 검사(계획 B-15).
void main() {
  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  String rel(File f) => f.path.replaceAll(r'\', '/');

  test('lib 파일이 있다', () {
    expect(libFiles, isNotEmpty);
  });

  test('package:flutter/material.dart를 쓰지 않는다', () {
    for (final f in libFiles) {
      expect(
        f.readAsStringSync().contains('package:flutter/material.dart'),
        isFalse,
        reason: rel(f),
      );
    }
  });

  test('Color(0x...)는 lib/src/theme/ 안에서만 쓴다', () {
    for (final f in libFiles) {
      if (rel(f).startsWith('lib/src/theme/')) continue;
      expect(
        RegExp(r'Color\(\s*0x').hasMatch(f.readAsStringSync()),
        isFalse,
        reason: rel(f),
      );
    }
  });

  test('네트워크를 쓰지 않는다', () {
    final banned = [
      RegExp(r'''package:http/'''),
      RegExp(r'\bHttpClient\b'),
      RegExp(r'\b(Raw)?Socket\b'),
      RegExp(r'\bWebSocket\b'),
      RegExp(r'''import\s+['"]dart:io['"]'''),
    ];
    for (final f in libFiles) {
      final text = f.readAsStringSync();
      for (final b in banned) {
        expect(b.hasMatch(text), isFalse, reason: '${rel(f)}: ${b.pattern}');
      }
    }
  });

  test('출시용 Android 매니페스트에 INTERNET 권한이 없다', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest.contains('android.permission.INTERNET'), isFalse);
    expect(manifest.contains('android:label="GAME"'), isTrue);
  });

  test('허용된 패키지만 쓴다', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final deps = RegExp(
      r'^dependencies:\n((?:[ #].*\n|\n)*)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1)!;
    final names = RegExp(
      r'^  (\w+):',
      multiLine: true,
    ).allMatches(deps).map((m) => m.group(1)).toSet();
    expect(
      names.difference({
        'flutter',
        'material_ui',
        'flutter_localizations',
        'intl',
        'shared_preferences',
        'package_info_plus',
      }),
      isEmpty,
    );
  });

  test('스도쿠 엔진·생성기는 순수 Dart(flutter·화면 import 없음)', () {
    for (final name in ['sudoku_engine.dart', 'sudoku_generator.dart']) {
      final text = File('lib/src/games/sudoku/$name').readAsStringSync();
      final imports = RegExp(
        r'''^import\s+['"]([^'"]+)['"]''',
        multiLine: true,
      ).allMatches(text).map((m) => m.group(1)!).toList();
      for (final i in imports) {
        expect(
          i == 'dart:math' ||
              i == '../../core/difficulty.dart' ||
              i == 'sudoku_engine.dart',
          isTrue,
          reason: '$name: $i',
        );
      }
    }
  });

  test('블록 조각·엔진·입력은 순수 Dart(flutter·화면 import 없음)', () {
    for (final name in [
      'blocks_pieces.dart',
      'blocks_engine.dart',
      'blocks_input.dart',
    ]) {
      final text = File('lib/src/games/blocks/$name').readAsStringSync();
      final imports = RegExp(
        r'''^import\s+['"]([^'"]+)['"]''',
        multiLine: true,
      ).allMatches(text).map((m) => m.group(1)!).toList();
      for (final i in imports) {
        expect(
          i == 'dart:math' || i == 'blocks_pieces.dart',
          isTrue,
          reason: '$name: $i',
        );
      }
    }
  });

  test('지뢰·합치기 엔진은 순수 Dart(flutter·화면 import 없음)', () {
    for (final path in [
      'lib/src/games/mines/mines_engine.dart',
      'lib/src/games/merge/merge_engine.dart',
    ]) {
      final text = File(path).readAsStringSync();
      final imports = RegExp(
        r'''^import\s+['"]([^'"]+)['"]''',
        multiLine: true,
      ).allMatches(text).map((m) => m.group(1)!).toList();
      for (final i in imports) {
        expect(
          i == 'dart:math' || i == '../../core/difficulty.dart',
          isTrue,
          reason: '$path: $i',
        );
      }
    }
  });

  test('마지막 게임의 스테이지 규칙은 순수 Dart(flutter·화면 import 없음)', () {
    final files = Directory('lib/src/games/finale')
        .listSync()
        .whereType<File>()
        .where(
          (f) =>
              RegExp(r'(stage_\w+|finale_stage|finale_run)\.dart$')
                  .hasMatch(f.path),
        )
        .toList();
    expect(files, hasLength(10));
    for (final f in files) {
      final imports = RegExp(
        r'''^import\s+['"]([^'"]+)['"]''',
        multiLine: true,
      ).allMatches(f.readAsStringSync()).map((m) => m.group(1)!);
      for (final i in imports) {
        expect(
          i == 'dart:math' ||
              i == '../solitaire/cards.dart' ||
              i == '../blocks/blocks_pieces.dart' ||
              RegExp(r'^(stage_\w+|finale_stage)\.dart$').hasMatch(i),
          isTrue,
          reason: '${f.path}: $i',
        );
      }
    }
  });

  test('비행기 슈팅 규칙은 순수 Dart이고 화면은 Timer를 쓰지 않는다', () {
    final engine = File('lib/src/games/shooter/shooter_engine.dart')
        .readAsStringSync();
    final imports = RegExp(
      r'''^import\s+['"]([^'"]+)['"]''',
      multiLine: true,
    ).allMatches(engine).map((m) => m.group(1));
    expect(imports, ['dart:math']);
    for (final f in Directory('lib/src/games/shooter').listSync()) {
      if (f is! File) continue;
      expect(
        RegExp(r'\bTimer\b').hasMatch(f.readAsStringSync()),
        isFalse,
        reason: f.path,
      );
    }
  });

  test('블록 화면은 Timer를 쓰지 않는다(반복은 Ticker 안에서)', () {
    for (final f in Directory('lib/src/games/blocks').listSync()) {
      if (f is! File) continue;
      expect(
        RegExp(r'\bTimer\b').hasMatch(f.readAsStringSync()),
        isFalse,
        reason: f.path,
      );
    }
  });

  test('솔리테어 카드·엔진은 순수 Dart, 자리 계산은 dart:ui만', () {
    final allowed = {
      'lib/src/games/solitaire/cards.dart': <String>{},
      'lib/src/games/solitaire/solitaire_engine.dart': {
        'dart:math',
        'cards.dart',
      },
      'lib/src/games/solitaire/solitaire_layout.dart': {
        'dart:math',
        'dart:ui',
        'solitaire_engine.dart',
      },
    };
    for (final e in allowed.entries) {
      final text = File(e.key).readAsStringSync();
      final imports = RegExp(
        r'''^import\s+['"]([^'"]+)['"]''',
        multiLine: true,
      ).allMatches(text).map((m) => m.group(1)!).toList();
      for (final i in imports) {
        expect(e.value.contains(i), isTrue, reason: '${e.key}: $i');
      }
    }
  });

  test('lib와 번역 파일에 카드 무늬 글자(♠♥♦♣ 등)가 없다', () {
    final suits = RegExp('[\u2660-\u2667]');
    final files = [
      ...libFiles,
      File('lib/src/l10n/app_en.arb'),
      File('lib/src/l10n/app_ko.arb'),
    ];
    for (final f in files) {
      expect(suits.hasMatch(f.readAsStringSync()), isFalse, reason: rel(f));
    }
  });

  test('솔리테어 화면 글에 다른 제품 이름(Klondike·클론다이크)이 없다', () {
    final banned = RegExp('klondike|클론다이크', caseSensitive: false);
    for (final f in [
      File('lib/src/l10n/app_en.arb'),
      File('lib/src/l10n/app_ko.arb'),
    ]) {
      expect(banned.hasMatch(f.readAsStringSync()), isFalse, reason: rel(f));
    }
  });

  test('오목 엔진·AI는 순수 Dart(flutter import 없음)', () {
    final allowed = {
      'lib/src/games/omok/omok_engine.dart': <String>{},
      'lib/src/games/omok/omok_ai.dart': {
        'dart:math',
        '../../core/difficulty.dart',
        'omok_engine.dart',
      },
    };
    for (final e in allowed.entries) {
      final text = File(e.key).readAsStringSync();
      final imports = RegExp(
        r'''^import\s+['"]([^'"]+)['"]''',
        multiLine: true,
      ).allMatches(text).map((m) => m.group(1)!).toList();
      for (final i in imports) {
        expect(e.value.contains(i), isTrue, reason: '${e.key}: $i');
      }
    }
    // 오목 컴퓨터는 isolate·compute·시간 예산을 쓰지 않는다(가짜 시간 테스트).
    for (final f in Directory('lib/src/games/omok').listSync()) {
      if (f is! File) continue;
      final text = f.readAsStringSync();
      expect(
        RegExp(r'\bcompute\(|Isolate|Stopwatch').hasMatch(text),
        isFalse,
        reason: f.path,
      );
    }
  });

  test('오목 화면 글에 다른 제품 이름(렌주·Gomoku Pro)이 없다', () {
    final banned = RegExp('renju|렌주|gomoku pro', caseSensitive: false);
    for (final f in [
      File('lib/src/l10n/app_en.arb'),
      File('lib/src/l10n/app_ko.arb'),
    ]) {
      expect(banned.hasMatch(f.readAsStringSync()), isFalse, reason: rel(f));
    }
  });

  test('화면 글·스토어 글·방침·README에 다른 게임 상표 이름이 없다(M5)', () {
    // trademark-check.md·qa·계획 문서는 '피한 이름'을 적어야 하므로 뺀다.
    // lib 코드의 MergeEngine.target = 2048 상수는 화면 글이 아니라 뺀다.
    final banned = RegExp(
      r'tetris|테트리스|2048|minesweeper|마인스위퍼|othello|오델로|threes|renju|렌주|raiden|라이덴|raystorm|레이스톰',
      caseSensitive: false,
    );
    for (final path in [
      'lib/src/l10n/app_en.arb',
      'lib/src/l10n/app_ko.arb',
      'docs/store.md',
      'docs/privacy.md',
      'README.md',
    ]) {
      final m = banned.firstMatch(File(path).readAsStringSync());
      expect(m, isNull, reason: '$path: ${m?.group(0)}');
    }
  });

  test('홈 그림은 도형으로만 그린다(이미지·자산 없음, 상표 글자 없음)', () {
    final art = File('lib/src/screens/home_art.dart').readAsStringSync();
    for (final banned in [
      RegExp(r'\bImage\.'),
      RegExp(r'\bAssetImage\b'),
      RegExp(r'\bImage\('),
      RegExp('assets/'),
      RegExp('2048'),
    ]) {
      expect(banned.hasMatch(art), isFalse, reason: banned.pattern);
    }
    // 홈 화면 파일 전체에도 '2048' 글자가 없다.
    for (final f in libFiles.where((f) => rel(f).contains('screens/home'))) {
      expect(f.readAsStringSync().contains('2048'), isFalse, reason: rel(f));
    }
  });
}
