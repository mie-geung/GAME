import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/format.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/records.dart';
import 'package:game/src/core/save_store.dart';
import 'package:game/src/core/settings.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_game.dart';
import 'support/harness.dart';

/// 검정(docs/qa/m0-audit.md)의 행렬 점검을 실제로 돌리는 테스트.
/// 조합마다 기대를 확인한다. `--dart-define=AUDIT=true`로 돌리면
/// `AUDIT|…` 줄을 찍어 점검표를 만들 때 쓴다(평소에는 조용함).
const _audit = bool.fromEnvironment('AUDIT');

void _log(String area, String target, String what, String result) {
  // ignore: avoid_print
  if (_audit) print('AUDIT|$area|$target|$what|$result');
}

Map<String, Object?> _base(GameId id) => {
  'v': 1,
  'game': id.name,
  'difficulty': id.hasDifficulty ? 'normal' : null,
  'elapsedMs': 754000,
  'savedAt': 100,
  'progress': {'kind': 'moves', 'value': 3},
  'state': {'a': 1},
};

void main() {
  group('저장 해석 행렬', () {
    // (이름, 바꾸기, 읽혀야 하는지)
    final cases = <(String, void Function(Map<String, Object?>, GameId), bool)>[
      ('그대로', (m, _) {}, true),
      ('v 없음', (m, _) => m.remove('v'), false),
      ('v=2', (m, _) => m['v'] = 2, false),
      ('v="1"', (m, _) => m['v'] = '1', false),
      (
        'game 다름',
        (m, id) => m['game'] = id == GameId.omok ? 'sudoku' : 'omok',
        false,
      ),
      ('game 모름', (m, _) => m['game'] = 'chess', false),
      ('game 없음', (m, _) => m.remove('game'), false),
      ('난이도 모름', (m, _) => m['difficulty'] = 'extreme', false),
      ('난이도 숫자', (m, _) => m['difficulty'] = 1, false),
      ('elapsed 음수', (m, _) => m['elapsedMs'] = -1, false),
      ('elapsed 실수', (m, _) => m['elapsedMs'] = 1.5, false),
      ('elapsed 글자', (m, _) => m['elapsedMs'] = '1', false),
      ('elapsed 상한 넘음(잘림)', (m, _) => m['elapsedMs'] = maxElapsedMs + 5, true),
      ('elapsed 2^53', (m, _) => m['elapsedMs'] = 9007199254740992, true),
      ('savedAt 음수', (m, _) => m['savedAt'] = -5, false),
      ('savedAt 없음', (m, _) => m.remove('savedAt'), false),
      ('state 배열', (m, _) => m['state'] = [1], false),
      ('state null', (m, _) => m['state'] = null, false),
      ('state 빈 객체', (m, _) => m['state'] = <String, Object?>{}, true),
      (
        'progress 모르는 kind(저장 유지)',
        (m, _) => m['progress'] = {'kind': 'x', 'value': 1},
        true,
      ),
      (
        'progress 음수(저장 유지)',
        (m, _) => m['progress'] = {'kind': 'moves', 'value': -1},
        true,
      ),
      ('progress 배열(저장 유지)', (m, _) => m['progress'] = [1], true),
      ('추가 필드', (m, _) => m['extra'] = true, true),
    ];
    for (final id in GameId.values) {
      for (final (name, mutate, ok) in cases) {
        test('${id.name}: $name', () {
          final m = _base(id);
          mutate(m, id);
          final save = SavedGame.tryParse(jsonEncode(m), id);
          expect(save != null, ok);
          if (save != null) {
            expect(save.elapsedMs, inInclusiveRange(0, maxElapsedMs));
          }
          _log(
            'fuzz',
            'SavedGame.tryParse(${id.name})',
            name,
            ok ? '읽힘(기대대로)' : 'null(기대대로)',
          );
        });
      }
      for (final raw in ['', 'null', '[]', '1', '"x"', '{', '{"v":1}']) {
        test('${id.name}: 원문 $raw', () {
          expect(SavedGame.tryParse(raw, id), isNull);
          _log(
            'fuzz',
            'SavedGame.tryParse(${id.name})',
            '원문 `$raw`',
            'null(기대대로)',
          );
        });
      }
      test('${id.name}: 난이도 유무 규칙', () {
        final m = _base(id)..['difficulty'] = id.hasDifficulty ? null : 'easy';
        expect(SavedGame.tryParse(jsonEncode(m), id), isNull);
        _log(
          'fuzz',
          'SavedGame.tryParse(${id.name})',
          '난이도 유무가 게임과 반대',
          'null(기대대로)',
        );
      });
    }
  });

  group('기록 버킷 해석 행렬', () {
    const fields = ['wins', 'losses', 'draws', 'played'];
    const optional = ['bestMs', 'bestScore', 'bestTile', 'fewestMoves'];
    final bad = <(String, Object?)>[
      ('-1', -1),
      ('1.5', 1.5),
      ('"3"', '3'),
      ('true', true),
      ('[]', <Object?>[]),
      ('{}', <String, Object?>{}),
    ];
    Map<String, Object?> good() => {
      'wins': 1,
      'losses': 1,
      'draws': 0,
      'played': 2,
      'bestMs': 1000,
      'bestScore': null,
      'bestTile': null,
      'fewestMoves': null,
    };
    for (final f in [...fields, ...optional]) {
      for (final (label, v) in bad) {
        test('$f=$label', () {
          final m = good()..[f] = v;
          expect(RecordBucket.tryParse(m), isNull);
          _log('fuzz', 'RecordBucket.tryParse', '$f=$label', '버림(기대대로)');
        });
      }
      test('$f 없음', () {
        final m = good()..remove(f);
        final b = RecordBucket.tryParse(m);
        expect(b == null, fields.contains(f));
        _log(
          'fuzz',
          'RecordBucket.tryParse',
          '$f 없음',
          fields.contains(f) ? '버림(기대대로)' : '빈 값으로 읽힘(기대대로)',
        );
      });
      test('$f=2^40 자르기', () {
        final m = good()..[f] = 1 << 40;
        final b = RecordBucket.tryParse(m)!;
        expect(b.toJson()[f], maxRecordValue);
        _log('fuzz', 'RecordBucket.tryParse', '$f=2^40', '2^31-1로 자름');
      });
    }
  });

  group('applyResult 행렬', () {
    final befores = <String, RecordBucket>{
      '빈 버킷': RecordBucket.empty,
      '좋은 기록 있음': const RecordBucket(
        played: 3,
        wins: 2,
        bestMs: 1000,
        bestScore: 500,
      ),
      '나쁜 기록 있음': const RecordBucket(
        played: 3,
        wins: 2,
        bestMs: 900000,
        bestScore: 10,
      ),
      '상한 값': const RecordBucket(
        played: maxRecordValue,
        wins: maxRecordValue,
        losses: maxRecordValue,
        draws: maxRecordValue,
        bestMs: 0,
        bestScore: maxRecordValue,
      ),
    };
    for (final b in befores.entries) {
      for (final o in GameOutcome.values) {
        for (final score in [null, 0, 600]) {
          test('${b.key} · ${o.name} · score=$score', () {
            final r = applyResult(
              b.value,
              GameResult(
                game: GameId.merge,
                outcome: o,
                elapsedMs: 5000,
                score: score,
              ),
            );
            final a = r.after;
            expect(
              a.played,
              b.value.played == maxRecordValue
                  ? maxRecordValue
                  : b.value.played + 1,
            );
            for (final v in [a.wins, a.losses, a.draws, a.played]) {
              expect(v, inInclusiveRange(0, maxRecordValue));
            }
            if (o != GameOutcome.won) expect(a.bestMs, b.value.bestMs);
            final faster =
                a.bestMs != null &&
                (b.value.bestMs == null || a.bestMs! < b.value.bestMs!);
            final higher =
                a.bestScore != null &&
                a.bestScore! > 0 &&
                (b.value.bestScore == null ||
                    a.bestScore! > b.value.bestScore!);
            expect(r.isNewBest, faster || higher);
            _log(
              'rules',
              'applyResult',
              '${b.key} · ${o.name} · score=$score',
              '규칙 B-7 성립',
            );
          });
        }
      }
    }
  });

  group('기록 요약 행렬', () {
    final records = <String, GameRecord>{
      '없음': GameRecord.empty,
      '이김 하나': const GameRecord(
        last: Difficulty.normal,
        buckets: {
          'normal': RecordBucket(played: 1, wins: 1, bestMs: 252000),
          'all': RecordBucket(
            played: 1,
            wins: 1,
            bestMs: 238000,
            bestScore: 12480,
            bestTile: 512,
          ),
        },
      ),
      '진 판만': const GameRecord(
        last: Difficulty.easy,
        buckets: {
          'easy': RecordBucket(played: 1, losses: 1),
          'all': RecordBucket(played: 1, losses: 1),
        },
      ),
      '상한 값': const GameRecord(
        last: Difficulty.hard,
        buckets: {
          'hard': RecordBucket(
            played: maxRecordValue,
            wins: maxRecordValue,
            bestMs: maxElapsedMs,
          ),
          'all': RecordBucket(
            played: maxRecordValue,
            wins: maxRecordValue,
            losses: maxRecordValue,
            bestMs: maxElapsedMs,
            bestScore: maxRecordValue,
            bestTile: maxRecordValue,
          ),
        },
      ),
      'last 없음': const GameRecord(
        buckets: {'normal': RecordBucket(played: 1, wins: 1, bestMs: 1000)},
      ),
      '손상 원문': GameRecord.parse('{"v":1,"b":{"all":{"wins":-1}}}'),
    };
    for (final locale in const [Locale('en'), Locale('ko')]) {
      final l = lookupAppLocalizations(locale);
      for (final g in gameRegistry) {
        for (final r in records.entries) {
          test('${locale.languageCode} ${g.id.name} ${r.key}', () {
            final home = g.homeSummary(l, r.value);
            final rec = g.recordSummary(l, r.value);
            expect(rec, isNotEmpty);
            expect(home.length, lessThan(40));
            if (r.value.isEmpty) expect(home, isEmpty);
            _log(
              'summary',
              '${g.id.name}.homeSummary/recordSummary',
              '${locale.languageCode} · ${r.key}',
              '“$home” / “$rec”',
            );
          });
        }
      }
    }
  });

  group('글자 만들기 행렬', () {
    for (final ms in [
      -1,
      0,
      999,
      1000,
      59999,
      60000,
      3599999,
      3600000,
      3661000,
      35999000,
      359999000,
      359999999,
      360000000,
      1 << 40,
    ]) {
      test('formatClock($ms)', () {
        final s = formatClock(ms);
        expect(s, matches(RegExp(r'^(\d{1,2}:)?\d{2}:\d{2}$')));
        _log('format', 'formatClock', '$ms', s);
      });
    }
    for (final v in [
      '1.0.0',
      '1.0.0+1',
      '1.0.2',
      '1.10.0',
      '2.0',
      '1',
      '',
      ' 1.0.0 ',
      '1.0.0-beta',
      '1.0.0.0',
    ]) {
      test('shortVersion("$v")', () {
        final s = shortVersion(v);
        expect(s, isNot(contains('+')));
        _log('format', 'shortVersion', '"$v"', '"$s"');
      });
    }
    for (final loc in ['en', 'ko']) {
      for (final n in [0, 7, 999, 1000, 12480, 2147483647]) {
        test('formatNumber($n, $loc)', () {
          final s = formatNumber(n, loc);
          expect(s.replaceAll(',', ''), '$n');
          _log('format', 'formatNumber', '$n · $loc', s);
        });
      }
    }
  });

  group('설정 해석 행렬', () {
    for (final raw in [
      '',
      '{',
      '[]',
      'null',
      '{"v":2,"sound":false}',
      '{"v":1,"sound":"no"}',
      '{"v":1,"sound":0}',
      '{"v":1}',
      '{"v":1,"sound":false,"haptics":false}',
      '{"v":1,"haptics":false,"x":1}',
    ]) {
      test('settings $raw', () {
        final s = GameSettings(MemoryStorage({'settings': raw}));
        final want = raw.contains('"v":1') && raw.contains('"sound":false');
        expect(s.sound, !want);
        _log(
          'fuzz',
          'GameSettings._read',
          '`$raw`',
          'sound=${s.sound} haptics=${s.haptics}',
        );
      });
    }
  });

  group('화면 넘침 행렬', () {
    final sizes = {
      '393×852': const Size(393, 852),
      '320×568': const Size(320, 568),
    };
    for (final locale in const [Locale('ko'), Locale('en')]) {
      for (final scale in [1.0, 1.3]) {
        for (final size in sizes.entries) {
          final tag = '${locale.languageCode} · ${scale}x · ${size.key}';
          Future<void> pump(WidgetTester tester, MemoryStorage storage) async {
            await pumpGameApp(
              tester,
              storage: storage,
              games: FakeGames().both,
              locale: locale,
              textScale: scale,
            );
            tester.view.physicalSize = size.value * 3;
            await tester.pumpAndSettle();
          }

          String t(String ko, String en) =>
              locale.languageCode == 'ko' ? ko : en;

          testWidgets('홈 $tag', (tester) async {
            await pump(
              tester,
              MemoryStorage({
                'save.sudoku': saveJson('sudoku', difficulty: 'normal'),
                'records.blocks': '{"v":1,"b":{"all":{"wins":0,"losses":0,"draws":0,"played":1,"bestScore":2147483647}}}',
              }),
            );
            expect(tester.takeException(), isNull);
            // 두 페이지(이어서 줄 있는 스도쿠, 긴 요약의 블록)를 모두 본다.
            await showHomeGame(tester, GameId.blocks);
            expect(tester.takeException(), isNull);
            _log('layout', '01 홈 v2(이어서 줄·긴 요약)', tag, '넘침 없음');
          });
          testWidgets('설정 $tag', (tester) async {
            await pump(tester, MemoryStorage());
            await tester.tap(find.byTooltip(t('기록과 설정', 'Records & settings')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await tester.tap(find.byKey(const ValueKey('clear-records')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            _log('layout', '02 설정 + 기록 지우기 대화상자', tag, '넘침 없음');
          });
          testWidgets('시트·결과 $tag', (tester) async {
            await pump(tester, MemoryStorage());
            await tapHomeStart(tester, GameId.sudoku);
            expect(tester.takeException(), isNull);
            _log('layout', '05 난이도 시트', tag, '넘침 없음');
            await tester.tap(find.text(t('시작하기', 'Start')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            _log('layout', '게임 틀', tag, '넘침 없음');
            await tester.tap(find.byTooltip(t('규칙 보기', 'Rules')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            _log('layout', '03 규칙 시트', tag, '넘침 없음');
            await tester.tap(find.text(t('알겠어요', 'Got it')));
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip(t('멈춤', 'Pause')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            _log('layout', '04 멈춤 시트', tag, '넘침 없음');
            await tester.tap(find.text(t('계속하기', 'Continue')));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('fake-win')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            _log('layout', '06 결과 카드', tag, '넘침 없음');
            await unmount(tester);
          });
        }
      }
    }
  });
}
