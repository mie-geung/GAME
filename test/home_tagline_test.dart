import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/l10n/app_localizations_en.dart';
import 'package:game/src/theme/game_text.dart';

/// M5 B-5: 영어 홈 설명 8개가 320 폭(글자 줄 272) × 글자 1.3배에서 한 줄.
/// 위젯 테스트 기본 글꼴(Ahem)로는 폭을 잴 수 없어서 Inter를 직접 읽어 잰다.
void main() {
  setUpAll(() async {
    final bytes = File('assets/fonts/Inter-Regular.ttf').readAsBytesSync();
    final loader = FontLoader(GameText.homeTagline.fontFamily!)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  });

  final en = AppLocalizationsEn();
  final taglines = {
    'sudoku': en.sudokuTagline,
    'blocks': en.blocksTagline,
    'mines': en.minesTagline,
    'merge': en.mergeTagline,
    'solitaire': en.solitaireTagline,
    'omok': en.omokTagline,
    'shooter': en.shooterTagline,
    'finale': en.finaleTagline,
  };

  test('바뀐 영어 문구 3개', () {
    expect(en.minesTagline, 'Read numbers, dodge mines');
    expect(en.mergeTagline, 'Slide and merge numbers');
    expect(en.omokTagline, 'Five in a row vs. computer');
  });

  for (final MapEntry(key: id, value: text) in taglines.entries) {
    test('$id "$text": 272 폭 × 1.3배에서 한 줄', () {
      final painter = TextPainter(
        text: TextSpan(text: text, style: GameText.homeTagline),
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(1.3),
      )..layout(maxWidth: 272);
      // Inter로 잰 폭이 Ahem(글자마다 1em = 19.5)보다 확실히 좁아야 진짜 Inter.
      final ahem = TextPainter(
        text: TextSpan(
          text: text,
          style: GameText.homeTagline.copyWith(fontFamily: 'Ahem'),
        ),
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(1.3),
      )..layout();
      expect(painter.computeLineMetrics().length, 1, reason: text);
      final single = TextPainter(
        text: TextSpan(text: text, style: GameText.homeTagline),
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(1.3),
      )..layout();
      expect(single.width, lessThan(272), reason: '$text ${single.width}');
      expect(single.width, lessThan(ahem.width * 0.8), reason: 'Inter로 쟀는지');
      painter.dispose();
      ahem.dispose();
      single.dispose();
    });
  }
}
