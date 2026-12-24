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
  String get sound => 'Sound effects';

  @override
  String get music => 'Music';

  @override
  String get soundCredits =>
      'Music by Joth, The Cynic Project, yd, Wolfgang_ · Sound effects by Kenney';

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
  String get backToHome => 'Home';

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
  String get minesTagline => 'Read numbers, dodge mines';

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
  String get mergeTagline => 'Slide and merge numbers';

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
  String get omokTagline => 'Five in a row vs. computer';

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

  @override
  String get finaleName => 'Unknown';

  @override
  String get finaleTagline => 'Each door, a new game';

  @override
  String get finaleRule1 =>
      'Go through the shining door and a different game begins. The order is shuffled every lap.';

  @override
  String get finaleRule2 =>
      'Seven doors and the last board make one lap. There are five laps, and each adds a new rule.';

  @override
  String get finaleRule3 =>
      'If you get caught, you start again from the same stage. The first 5 seconds are practice.';

  @override
  String finaleReached(int lap, int stage) {
    return 'Reached lap $lap, stage $stage';
  }

  @override
  String finaleReachedLast(int lap) {
    return 'Reached lap $lap, the last board';
  }

  @override
  String finaleFarthest(int lap, int stage) {
    return 'Farthest: lap $lap, stage $stage';
  }

  @override
  String finaleFarthestLast(int lap) {
    return 'Farthest: lap $lap, the last board';
  }

  @override
  String finaleLapTime(int lap, String time) {
    return 'Lap $lap $time';
  }

  @override
  String progressStage(int lap, int stage) {
    return 'Lap $lap, stage $stage';
  }

  @override
  String progressStageLast(int lap) {
    return 'Lap $lap, last board';
  }

  @override
  String get finaleBlocks => 'Blocks';

  @override
  String get finaleSudoku => 'Sudoku';

  @override
  String get finaleMines => 'Mines';

  @override
  String get finaleMerge => 'Merge';

  @override
  String get finaleCards => 'Solitaire';

  @override
  String get finaleOmok => 'Omok';

  @override
  String get finalePlane => 'Plane';

  @override
  String get finaleLast => 'The last board';

  @override
  String get finaleBlocksGuide => 'Hold the left or right side to move';

  @override
  String get finaleSudokuGuide => 'Swipe to run. The dark fills your path';

  @override
  String get finaleMinesGuide => 'Slide to scan, tap a safe square to walk';

  @override
  String get finaleMergeGuide =>
      'Swipe to run. Merge equals, avoid bigger ones';

  @override
  String get finaleCardsGuide => 'Tap left or right. Alternate red and black';

  @override
  String get finaleOmokGuide => 'Pull and let go to bump. Fall off and it ends';

  @override
  String get finalePlaneGuide => 'Slide to steer. Dodge until the door';

  @override
  String get finaleLastGuide => 'Touch the floor to walk. Hide under the light';

  @override
  String get finaleBlocksLap2 => 'New rule: blocks fly in from the sides too';

  @override
  String get finaleBlocksLap3 => 'New rule: the left and right edges connect';

  @override
  String get finaleBlocksLap4 => 'New rule: a bigger board, a farther door';

  @override
  String get finaleBlocksLap5 =>
      'New rule: the biggest board, more blocks at once';

  @override
  String get finaleSudokuLap2 => 'New rule: walls move and paths change';

  @override
  String get finaleSudokuLap3 => 'New rule: you only see around you';

  @override
  String get finaleSudokuLap4 => 'New rule: the maze is bigger than the screen';

  @override
  String get finaleSudokuLap5 =>
      'New rule: the biggest maze, seen only around you';

  @override
  String get finaleMinesLap2 => 'New rule: 18 squares, in the fog';

  @override
  String get finaleMinesLap3 => 'New rule: 24 squares, and mines walk';

  @override
  String get finaleMinesLap4 => 'New rule: 28 squares, seven lanes wide';

  @override
  String get finaleMinesLap5 => 'New rule: 32 squares, and what you scan fades';

  @override
  String get finaleMergeLap2 => 'New rule: make 128. Big numbers merge too';

  @override
  String get finaleMergeLap3 => 'New rule: make 256. Some squares halve you';

  @override
  String get finaleMergeLap4 => 'New rule: make 512. The halving squares move';

  @override
  String get finaleMergeLap5 => 'New rule: make 1024. The door moves';

  @override
  String get finaleCardsLap2 => 'New rule: numbers must go down by one';

  @override
  String get finaleCardsLap3 =>
      'New rule: two walk together, floor and ceiling';

  @override
  String get finaleCardsLap4 =>
      'New rule: when the arrow points up, go up by one';

  @override
  String get finaleCardsLap5 =>
      'New rule: two walk together, following the arrow';

  @override
  String get finaleOmokLap2 => 'New rule: 12 stones, two at a time';

  @override
  String get finaleOmokLap3 => 'New rule: 16 stones on a tilting board';

  @override
  String get finaleOmokLap4 => 'New rule: 20 stones, and dark ones are heavy';

  @override
  String get finaleOmokLap5 => 'New rule: 24 stones that charge without rest';

  @override
  String get finaleOmokFive => 'Five stones in a row also end it.';

  @override
  String get finalePlaneLap2 => 'New rule: 45 seconds, through clouds';

  @override
  String get finalePlaneLap3 => 'New rule: 60 seconds. Leave the red circle';

  @override
  String get finalePlaneLap4 => 'New rule: 65 seconds, with side winds';

  @override
  String get finalePlaneLap5 =>
      'New rule: 75 seconds. The red circle never rests';

  @override
  String get finaleLastLap2 => 'New rule: the empty square moves';

  @override
  String get finaleLastLap3 => 'New rule: one of two squares closes';

  @override
  String get finaleLastLap4 =>
      'New rule: four falls. They move, then one closes';

  @override
  String get finaleLastLap5 =>
      'New rule: five falls. The light goes out, so remember';

  @override
  String get finaleBlocksStatus => 'Climb to the door at the top right';

  @override
  String get finaleSudokuStatus => 'The door is at the top right';

  @override
  String finaleMinesStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count squares to the door',
      one: '1 square to the door',
    );
    return '$_temp0';
  }

  @override
  String finaleMergeStatus(int goal) {
    return 'Make $goal to open the door';
  }

  @override
  String finaleCardsStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards left',
      one: '1 card left',
    );
    return '$_temp0';
  }

  @override
  String finaleOmokStatus(int done, int goal) {
    return 'Stones knocked off $done / $goal';
  }

  @override
  String finalePlaneStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds to the door',
      one: '1 second to the door',
    );
    return '$_temp0';
  }

  @override
  String finaleLastStatus(int done, int goal) {
    return '$done / $goal';
  }

  @override
  String get finaleOpenStatus => 'The door is open';

  @override
  String get finaleDoorGuide => 'You can\'t be hurt while it turns';

  @override
  String finaleProgress(int stage, int lap) {
    return 'Stage $stage of 7, lap $lap';
  }

  @override
  String get finaleRetry => 'Try this stage again';

  @override
  String get finaleCaught => 'Caught';

  @override
  String finaleLapDone(int lap) {
    return 'Lap $lap complete';
  }

  @override
  String finaleBest(String time) {
    return 'Fastest $time';
  }

  @override
  String finaleNextRules(int lap) {
    return 'A new rule appears in every stage of lap $lap';
  }

  @override
  String finaleStartLap(int lap) {
    return 'Start lap $lap';
  }

  @override
  String get finaleAllDone => 'You can now pick any stage';

  @override
  String get finalePick => 'Pick a stage';

  @override
  String finalePickLap(int lap) {
    return 'Lap $lap';
  }

  @override
  String get finaleFromStart => 'Start from lap 1';

  @override
  String get shooterName => 'Plane Shooter';

  @override
  String get shooterTagline => 'Dodge shots, hit planes';

  @override
  String get shooterRule1 => 'Slide to move your plane. It shoots by itself.';

  @override
  String get shooterRule2 =>
      'Avoid red shots and planes. Three hits and it is over.';

  @override
  String get shooterRule3 => 'In danger, tap the bomb to clear all red shots.';

  @override
  String get shooterScore => 'Score';

  @override
  String shooterStage(String stage) {
    return 'Stage $stage';
  }

  @override
  String shooterStageBoss(String stage) {
    return 'Stage $stage · Boss';
  }

  @override
  String get shooterPlanes => 'Planes left';

  @override
  String shooterPlanesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planes left',
      one: '1 plane left',
    );
    return '$_temp0';
  }

  @override
  String shooterBomb(int count) {
    return 'Bomb $count';
  }

  @override
  String get shooterHint => 'Slide anywhere to fly';

  @override
  String get shooterBoard => 'Sky board';

  @override
  String shooterResultDetail(String best, String stage) {
    return 'Best $best · Stage $stage';
  }
}
