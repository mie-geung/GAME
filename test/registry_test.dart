import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/records.dart';
import 'package:game/src/core/save_store.dart';
import 'package:game/src/games/blocks/blocks_page.dart';
import 'package:game/src/games/merge/merge_page.dart';
import 'package:game/src/games/mines/mines_page.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/games/solitaire/solitaire_page.dart';
import 'package:game/src/games/sudoku/sudoku_page.dart';
import 'package:game/src/l10n/app_localizations.dart';
import 'package:game/src/widgets/game_icons.dart';
import 'package:material_ui/material_ui.dart';

GameInfo _g(GameId id) => findGame(gameRegistry, id)!;

GameRecord _rec(Map<String, RecordBucket> b, {Difficulty? last}) =>
    GameRecord(last: last, buckets: b);

void main() {
  late AppLocalizations ko;
  late AppLocalizations en;

  setUpAll(() async {
    ko = await AppLocalizations.delegate.load(const Locale('ko'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('난이도 게임과 기록 방식', () {
    expect(_g(GameId.sudoku).difficulties, Difficulty.values);
    expect(_g(GameId.mines).recordsPerDifficulty, isTrue);
    expect(_g(GameId.omok).difficulties, Difficulty.values);
    expect(_g(GameId.omok).recordsPerDifficulty, isFalse);
    expect(_g(GameId.blocks).hasDifficulty, isFalse);
    expect(_g(GameId.merge).hasDifficulty, isFalse);
    expect(_g(GameId.solitaire).hasDifficulty, isFalse);
  });

  test('Figma 02·01 글자와 같은 요약', () {
    final sudoku = _rec({
      'easy': const RecordBucket(played: 1, wins: 1, bestMs: 171000),
      'normal': const RecordBucket(played: 1, wins: 1, bestMs: 252000),
    }, last: Difficulty.normal);
    expect(
      _g(GameId.sudoku).recordSummary(ko, sudoku),
      '쉬움 02:51 · 보통 04:12 · 어려움 —',
    );
    expect(_g(GameId.sudoku).homeSummary(ko, sudoku), '최고 04:12');

    final blocks = _rec({
      'all': const RecordBucket(played: 2, bestScore: 12480),
    });
    expect(_g(GameId.blocks).recordSummary(ko, blocks), '최고 점수 12,480');
    expect(_g(GameId.blocks).homeSummary(ko, blocks), '최고 12,480');

    final merge = _rec({
      'all': const RecordBucket(played: 2, bestScore: 8420, bestTile: 512),
    });
    expect(
      _g(GameId.merge).recordSummary(ko, merge),
      '최고 점수 8,420 · 가장 큰 수 512',
    );
    expect(_g(GameId.merge).homeSummary(ko, merge), '최고 8,420');

    final solitaire = _rec({
      'all': const RecordBucket(played: 9, wins: 7, bestMs: 238000),
    });
    expect(
      _g(GameId.solitaire).recordSummary(ko, solitaire),
      '7판 이김 · 가장 빠른 03:58',
    );
    expect(_g(GameId.solitaire).homeSummary(ko, solitaire), '이긴 판 7');

    final omok = _rec({
      'all': const RecordBucket(played: 5, wins: 3, losses: 2),
    }, last: Difficulty.hard);
    expect(_g(GameId.omok).recordSummary(ko, omok), '3판 이김 · 2판 짐');
    expect(_g(GameId.omok).homeSummary(ko, omok), '이긴 판 3');
    expect(_g(GameId.omok).homeSummary(en, omok), 'Won 3');
  });

  test('기록이 없으면 홈은 빈칸, 기록 화면은 —', () {
    for (final g in gameRegistry) {
      expect(g.homeSummary(ko, GameRecord.empty), '', reason: '${g.id}');
      expect(g.recordSummary(ko, GameRecord.empty), contains('—'));
    }
  });

  test('진행 글자', () {
    expect(
      progressLabel(ko, const SaveProgress(ProgressKind.cellsLeft, 47)),
      '47칸 남음',
    );
    expect(
      progressLabel(ko, const SaveProgress(ProgressKind.score, 8420)),
      '8,420점',
    );
    expect(
      progressLabel(ko, const SaveProgress(ProgressKind.minesLeft, 12)),
      '지뢰 12개 남음',
    );
    expect(
      progressLabel(ko, const SaveProgress(ProgressKind.cardsLeft, 31)),
      '남은 카드 31장',
    );
    expect(
      progressLabel(ko, const SaveProgress(ProgressKind.moves, 23)),
      '23수',
    );
    expect(
      progressLabel(en, const SaveProgress(ProgressKind.cellsLeft, 1)),
      '1 cell left',
    );
    expect(
      progressLabel(en, const SaveProgress(ProgressKind.moves, 2)),
      '2 moves',
    );
  });

  test('이름 + 난이도', () {
    expect(
      nameWithDifficulty(ko, _g(GameId.sudoku), Difficulty.normal),
      '스도쿠 · 보통',
    );
    expect(
      nameWithDifficulty(ko, _g(GameId.blocks), Difficulty.normal),
      '블록 내리기',
    );
    expect(nameWithDifficulty(ko, _g(GameId.sudoku), null), '스도쿠');
  });

  testWidgets('모든 선 아이콘을 그린다', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(
          children: [for (final i in LineIcon.values) GameIcon(i, size: 48)],
        ),
      ),
    );
    expect(find.byType(GameIcon), findsNWidgets(LineIcon.values.length));
    expect(tester.takeException(), isNull);
    for (final id in GameId.values) {
      expect(iconOf(id).name, id.name);
      expect(_g(id).icon(const Color(0xFF000000)), isA<LineIconPainter>());
    }
  });

  test('M1: 스도쿠는 켜져 있고 buildPage가 SudokuPage', () {
    final sudoku = _g(GameId.sudoku);
    expect(sudoku.enabled, isTrue);
    final page = sudoku.buildPage(const NewGame(Difficulty.hard));
    expect(page, isA<SudokuPage>());
    expect((page as SudokuPage).launch, isA<NewGame>());
  });

  test('M2: 블록 내리기는 켜져 있고 buildPage가 BlocksPage, 나머지는 꺼짐', () {
    final blocks = _g(GameId.blocks);
    expect(blocks.enabled, isTrue);
    expect(blocks.hasDifficulty, isFalse);
    final page = blocks.buildPage(const NewGame());
    expect(page, isA<BlocksPage>());
    expect((page as BlocksPage).launch, isA<NewGame>());
    const on = {
      GameId.sudoku,
      GameId.blocks,
      GameId.mines,
      GameId.merge,
      GameId.solitaire,
    };
    for (final id in GameId.values.where((g) => !on.contains(g))) {
      expect(_g(id).enabled, isFalse, reason: id.name);
    }
  });

  test('M3: 지뢰 찾기·숫자 합치기가 켜져 있고 buildPage가 각 페이지', () {
    final mines = _g(GameId.mines);
    expect(mines.enabled, isTrue);
    expect(mines.hasDifficulty, isTrue);
    expect(mines.recordsPerDifficulty, isTrue);
    final mp = mines.buildPage(const NewGame(Difficulty.easy));
    expect(mp, isA<MinesPage>());
    expect(((mp as MinesPage).launch as NewGame).difficulty, Difficulty.easy);
    final merge = _g(GameId.merge);
    expect(merge.enabled, isTrue);
    expect(merge.hasDifficulty, isFalse);
    expect(merge.recordsPerDifficulty, isFalse);
    final gp = merge.buildPage(const NewGame());
    expect(gp, isA<MergePage>());
    expect((gp as MergePage).launch, isA<NewGame>());
  });

  test('M4: 솔리테어가 켜져 있고 buildPage가 SolitairePage(난이도 없음)', () {
    final solitaire = _g(GameId.solitaire);
    expect(solitaire.enabled, isTrue);
    expect(solitaire.hasDifficulty, isFalse);
    expect(solitaire.recordsPerDifficulty, isFalse);
    final page = solitaire.buildPage(const NewGame());
    expect(page, isA<SolitairePage>());
    expect((page as SolitairePage).launch, isA<NewGame>());
  });
}
