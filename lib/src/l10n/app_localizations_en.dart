// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'GAME';

  @override
  String continueSemantics(String game) {
    return 'Continue $game';
  }

  @override
  String get recordsSection => 'Records';

  @override
  String get settingsSection => 'Settings';

  @override
  String get settingsTitle => 'Records & settings';

  @override
  String get sound => 'Sound';

  @override
  String get haptics => 'Vibration';

  @override
  String get clearRecords => 'Clear records';

  @override
  String get clearRecordsConfirmTitle => 'Clear records?';

  @override
  String get clearRecordsConfirmBody =>
      'Records for every game will be cleared. Games in progress stay.';

  @override
  String get clearRecordsConfirmAction => 'Clear';

  @override
  String get cancel => 'Cancel';

  @override
  String get privacyNote =>
      'No ads, no sign-up, no data collection. All records stay on this phone.';

  @override
  String versionLine(String version) {
    return 'GAME $version · MIE';
  }

  @override
  String get homeEmpty => 'Games are on the way.';

  @override
  String get homeStart => 'START';

  @override
  String get homeResume => 'Continue';

  @override
  String homeStartSemantics(String game) {
    return 'Start $game';
  }

  @override
  String homePageSemantics(int index, int total) {
    return 'Game $index of $total';
  }

  @override
  String get homeNextGame => 'Next game';

  @override
  String get homePrevGame => 'Previous game';

  @override
  String get back => 'Back';

  @override
  String get rules => 'Rules';

  @override
  String get pause => 'Pause';

  @override
  String rulesTitle(String game) {
    return '$game rules';
  }

  @override
  String get rulesOk => 'Got it';

  @override
  String get pausedTitle => 'Paused';

  @override
  String get pausedBody =>
      'Your game is saved automatically. You can continue later.';

  @override
  String get resume => 'Continue';

  @override
  String get newGame => 'New game';

  @override
  String get backToList => 'Back to list';

  @override
  String get chooseDifficulty => 'Choose a level';

  @override
  String get start => 'Start';

  @override
  String get difficultyEasy => 'Easy';

  @override
  String get difficultyNormal => 'Normal';

  @override
  String get difficultyHard => 'Hard';

  @override
  String get newBest => 'New best';

  @override
  String get noRecord => '—';

  @override
  String get resultSolved => 'Solved!';

  @override
  String get resultWon => 'You won';

  @override
  String get resultLost => 'You lost';

  @override
  String get resultDraw => 'Draw';

  @override
  String get resultGameOver => 'Game over';

  @override
  String progressCellsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cells left',
      one: '1 cell left',
    );
    return '$_temp0';
  }

  @override
  String progressScore(String score) {
    return '$score pts';
  }

  @override
  String progressMinesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mines left',
      one: '1 mine left',
    );
    return '$_temp0';
  }

  @override
  String progressCardsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards left',
      one: '1 card left',
    );
    return '$_temp0';
  }

  @override
  String progressMoves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moves',
      one: '1 move',
    );
    return '$_temp0';
  }

  @override
  String summaryBest(String value) {
    return 'Best $value';
  }

  @override
  String summaryWins(String count) {
    return 'Won $count';
  }

  @override
  String recordBestScore(String value) {
    return 'Best score $value';
  }

  @override
  String recordBestScoreTile(String score, String tile) {
    return 'Best score $score · Biggest $tile';
  }

  @override
  String recordLevelTime(String level, String time) {
    return '$level $time';
  }

  @override
  String recordWinsFastest(String wins, String time) {
    return '$wins won · Fastest $time';
  }

  @override
  String recordWinsLosses(String wins, String losses) {
    return '$wins won · $losses lost';
  }

  @override
  String get sudokuName => 'Sudoku';

  @override
  String get sudokuTagline => 'Fill the grid with 1 to 9';

  @override
  String get sudokuRule1 =>
      'Each row, column and bold 3×3 box holds 1 to 9 once.';

  @override
  String get sudokuRule2 => 'Tap a cell, then pick a number below.';

  @override
  String get sudokuRule3 => 'Turn on notes to write small candidate numbers.';

  @override
  String get sudokuHintEasy => 'Fewer blanks';

  @override
  String get sudokuHintNormal => 'Takes some thinking';

  @override
  String get sudokuHintHard => 'Takes a long think';

  @override
  String get blocksName => 'Block Drop';

  @override
  String get blocksTagline => 'Fill rows with falling blocks';

  @override
  String get blocksRule1 =>
      'Blocks fall from the top. Move and turn them to fill rows.';

  @override
  String get blocksRule2 => 'A full row disappears and gives you points.';

  @override
  String get blocksRule3 => 'The game ends when blocks reach the top.';

  @override
  String get minesName => 'Mines';

  @override
  String get minesTagline => 'Read the numbers, avoid the mines';

  @override
  String get minesRule1 =>
      'Tap a cell to open it. A number shows how many mines touch it.';

  @override
  String get minesRule2 => 'Long-press a cell to put a flag on a mine.';

  @override
  String get minesRule3 => 'Open every safe cell to win.';

  @override
  String get minesHintEasy => '9×9, 10 mines';

  @override
  String get minesHintNormal => '12×12, 24 mines';

  @override
  String get minesHintHard => '14×14, 36 mines';

  @override
  String get mergeName => 'Number Merge';

  @override
  String get mergeTagline => 'Slide equal numbers together';

  @override
  String get mergeRule1 => 'Swipe to move every tile that way.';

  @override
  String get mergeRule2 => 'Two equal numbers merge into one.';

  @override
  String get mergeRule3 => 'The game ends when nothing can move.';

  @override
  String get solitaireName => 'Solitaire';

  @override
  String get solitaireTagline => 'Sort the cards by suit';

  @override
  String get solitaireRule1 => 'Build each suit from A to K on the four piles.';

  @override
  String get solitaireRule2 =>
      'In the columns, stack cards one lower in alternating colors.';

  @override
  String get solitaireRule3 => 'Tap a card to move it where it can go.';

  @override
  String get omokName => 'Omok';

  @override
  String get omokTagline => 'Five in a row against the computer';

  @override
  String get omokRule1 => 'You play black and go first.';

  @override
  String get omokRule2 => 'Line up five stones in any direction to win.';

  @override
  String get omokRule3 => 'Block the computer before it makes five.';

  @override
  String get omokHintEasy => 'The computer makes mistakes';

  @override
  String get omokHintNormal => 'The computer looks one move ahead';

  @override
  String get omokHintHard => 'The computer looks two moves ahead';

  @override
  String get sudokuHint => 'Tap a cell, then pick a number';

  @override
  String get toolUndo => 'Undo';

  @override
  String get toolErase => 'Erase';

  @override
  String get toolNotesOff => 'Notes';

  @override
  String get toolNotesOn => 'Notes on';

  @override
  String get sudokuBoard => 'Sudoku board';

  @override
  String sudokuCellLabel(int row, int col, String content) {
    return 'Row $row, column $col, $content';
  }

  @override
  String sudokuCellGiven(int digit) {
    return '$digit, given';
  }

  @override
  String sudokuCellWrong(int digit) {
    return '$digit, wrong';
  }

  @override
  String get sudokuCellEmpty => 'empty';

  @override
  String sudokuCellNotes(String notes) {
    return 'empty, notes $notes';
  }

  @override
  String sudokuEnterDigit(int digit) {
    return 'Enter $digit';
  }

  @override
  String sudokuNoteDigit(int digit) {
    return 'Note $digit';
  }

  @override
  String get blocksNext => 'Next';

  @override
  String get blocksScore => 'Score';

  @override
  String get blocksLines => 'Lines';

  @override
  String get blocksLevel => 'Level';

  @override
  String get blocksLeft => 'Left';

  @override
  String get blocksRotate => 'Rotate';

  @override
  String get blocksRight => 'Right';

  @override
  String get blocksSoftDrop => 'Down';

  @override
  String get blocksHardDrop => 'Drop';

  @override
  String get blocksHint => 'Swipe or tap the board to play';

  @override
  String get blocksBoard => 'Block board';

  @override
  String blocksResultDetail(String best, String lines) {
    return 'Best $best · Lines $lines';
  }

  @override
  String get playAgain => 'Play again';

  @override
  String minesLeftInfo(int count) {
    return 'Mines left $count';
  }

  @override
  String get minesModeOpen => 'Open';

  @override
  String get minesModeFlag => 'Flag';

  @override
  String get minesHint => 'Long-press to flag. Your first tap is always safe.';

  @override
  String get minesHintFlag => 'Tap to flag, long-press to open.';

  @override
  String get minesBoard => 'Mine board';

  @override
  String minesCellLabel(int row, int col, String content) {
    return 'Row $row, column $col, $content';
  }

  @override
  String get minesCellClosed => 'closed';

  @override
  String get minesCellFlagged => 'flagged';

  @override
  String get minesCellEmpty => 'empty';

  @override
  String minesCellNumber(int count) {
    return '$count';
  }

  @override
  String get minesCellMine => 'mine';

  @override
  String get minesCellExploded => 'exploded mine';

  @override
  String get minesCellWrongFlag => 'wrong flag';

  @override
  String get mergeScore => 'Score';

  @override
  String get mergeBest => 'Best';

  @override
  String get mergeHint => 'Swipe to merge equal numbers';

  @override
  String get mergeBoard => 'Number board';

  @override
  String get mergeEmpty => 'empty';

  @override
  String mergeRowValue(int row, String cells) {
    return 'Row $row: $cells';
  }

  @override
  String get mergeSlideLeft => 'Slide left';

  @override
  String get mergeSlideRight => 'Slide right';

  @override
  String get mergeSlideUp => 'Slide up';

  @override
  String get mergeSlideDown => 'Slide down';

  @override
  String get mergeTargetTitle => 'Target number reached';

  @override
  String get mergeTargetDetail => 'Keep going for a bigger number';

  @override
  String get mergeEndHere => 'End here';

  @override
  String mergeResultDetail(String best, String tile) {
    return 'Best $best · Top tile $tile';
  }

  @override
  String solitaireMoves(int count) {
    return 'Moves $count';
  }

  @override
  String get solitaireHint => 'Tap a card to move it where it can go';

  @override
  String get solitaireAutoFinish => 'Auto finish';

  @override
  String get solitaireBoard => 'Card table';

  @override
  String solitaireStock(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '1 card',
    );
    return 'Stock, $_temp0';
  }

  @override
  String get solitaireRecycle => 'Turn the stock over';

  @override
  String get solitaireWaste => 'Waste';

  @override
  String solitaireFoundation(String suit, String card) {
    return '$suit pile, $card';
  }

  @override
  String solitaireFoundationEmpty(String suit) {
    return '$suit pile, empty';
  }

  @override
  String solitaireColumnEmpty(int col) {
    return 'Column $col, empty';
  }

  @override
  String get solitaireFaceDown => 'Face-down card';

  @override
  String solitaireCard(String rank, String suit) {
    return '$rank of $suit';
  }

  @override
  String get suitHeart => 'hearts';

  @override
  String get suitSpade => 'spades';

  @override
  String get suitDiamond => 'diamonds';

  @override
  String get suitClub => 'clubs';

  @override
  String get rankAce => 'Ace';

  @override
  String get rankJack => 'Jack';

  @override
  String get rankQueen => 'Queen';

  @override
  String get rankKing => 'King';

  @override
  String solitaireResultDetail(String moves, String best) {
    return 'Moves $moves · Fastest $best';
  }

  @override
  String get omokMe => 'You';

  @override
  String omokComputer(String level) {
    return 'Computer · $level';
  }

  @override
  String get omokYourTurn => 'Your turn';

  @override
  String get omokThinking => 'Thinking';

  @override
  String get omokHint => 'Get five in a row first to win';

  @override
  String get omokHintConfirm => 'Tap again to place';

  @override
  String get omokBoard => 'Omok board';

  @override
  String omokPointLabel(int row, int col, String content) {
    return 'Row $row, column $col, $content';
  }

  @override
  String get omokPointEmpty => 'empty';

  @override
  String get omokPointBlack => 'black stone';

  @override
  String get omokPointWhite => 'white stone';

  @override
  String omokPointLast(String content) {
    return '$content, last move';
  }
}
