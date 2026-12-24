import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ko'),
  ];

  /// App name
  ///
  /// In en, this message translates to:
  /// **'GAME'**
  String get appTitle;

  /// Screen reader label for the home START button when the game has a saved game
  ///
  /// In en, this message translates to:
  /// **'Continue {game}'**
  String continueSemantics(String game);

  /// No description provided for @recordsSection.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get recordsSection;

  /// No description provided for @settingsSection.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsSection;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Records & settings'**
  String get settingsTitle;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get sound;

  /// No description provided for @music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get music;

  /// No description provided for @soundCredits.
  ///
  /// In en, this message translates to:
  /// **'Music by Joth, The Cynic Project, yd, Wolfgang_ · Sound effects by Kenney'**
  String get soundCredits;

  /// No description provided for @haptics.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get haptics;

  /// No description provided for @clearRecords.
  ///
  /// In en, this message translates to:
  /// **'Clear records'**
  String get clearRecords;

  /// No description provided for @clearRecordsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear records?'**
  String get clearRecordsConfirmTitle;

  /// No description provided for @clearRecordsConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Records for every game will be cleared. Games in progress stay.'**
  String get clearRecordsConfirmBody;

  /// No description provided for @clearRecordsConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearRecordsConfirmAction;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @privacyNote.
  ///
  /// In en, this message translates to:
  /// **'No ads, no sign-up, no data collection. All records stay on this phone.'**
  String get privacyNote;

  /// No description provided for @versionLine.
  ///
  /// In en, this message translates to:
  /// **'GAME {version} · MIE'**
  String versionLine(String version);

  /// No description provided for @homeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Games are on the way.'**
  String get homeEmpty;

  /// Big button in the middle of a home page (English in both languages, as in Figma)
  ///
  /// In en, this message translates to:
  /// **'START'**
  String get homeStart;

  /// First part of the line under START when a game is in progress
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get homeResume;

  /// Screen reader label for START when there is no saved game
  ///
  /// In en, this message translates to:
  /// **'Start {game}'**
  String homeStartSemantics(String game);

  /// Screen reader label for one home page
  ///
  /// In en, this message translates to:
  /// **'Game {index} of {total}'**
  String homePageSemantics(int index, int total);

  /// Screen reader action: go to the next home page
  ///
  /// In en, this message translates to:
  /// **'Next game'**
  String get homeNextGame;

  /// Screen reader action: go to the previous home page
  ///
  /// In en, this message translates to:
  /// **'Previous game'**
  String get homePrevGame;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rules;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Rules sheet title
  ///
  /// In en, this message translates to:
  /// **'{game} rules'**
  String rulesTitle(String game);

  /// No description provided for @rulesOk.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get rulesOk;

  /// No description provided for @pausedTitle.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pausedTitle;

  /// No description provided for @pausedBody.
  ///
  /// In en, this message translates to:
  /// **'Your game is saved automatically. You can continue later.'**
  String get pausedBody;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get resume;

  /// No description provided for @newGame.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get newGame;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get backToHome;

  /// No description provided for @chooseDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Choose a level'**
  String get chooseDifficulty;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @difficultyEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get difficultyEasy;

  /// No description provided for @difficultyNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get difficultyNormal;

  /// No description provided for @difficultyHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get difficultyHard;

  /// No description provided for @newBest.
  ///
  /// In en, this message translates to:
  /// **'New best'**
  String get newBest;

  /// Shown when there is no record yet
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get noRecord;

  /// No description provided for @resultSolved.
  ///
  /// In en, this message translates to:
  /// **'Solved!'**
  String get resultSolved;

  /// No description provided for @resultWon.
  ///
  /// In en, this message translates to:
  /// **'You won'**
  String get resultWon;

  /// No description provided for @resultLost.
  ///
  /// In en, this message translates to:
  /// **'You lost'**
  String get resultLost;

  /// No description provided for @resultDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get resultDraw;

  /// No description provided for @resultGameOver.
  ///
  /// In en, this message translates to:
  /// **'Game over'**
  String get resultGameOver;

  /// No description provided for @progressCellsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cell left} other{{count} cells left}}'**
  String progressCellsLeft(int count);

  /// No description provided for @progressScore.
  ///
  /// In en, this message translates to:
  /// **'{score} pts'**
  String progressScore(String score);

  /// No description provided for @progressMinesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mine left} other{{count} mines left}}'**
  String progressMinesLeft(int count);

  /// No description provided for @progressCardsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card left} other{{count} cards left}}'**
  String progressCardsLeft(int count);

  /// No description provided for @progressMoves.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 move} other{{count} moves}}'**
  String progressMoves(int count);

  /// Home list summary
  ///
  /// In en, this message translates to:
  /// **'Best {value}'**
  String summaryBest(String value);

  /// Home list summary
  ///
  /// In en, this message translates to:
  /// **'Won {count}'**
  String summaryWins(String count);

  /// No description provided for @recordBestScore.
  ///
  /// In en, this message translates to:
  /// **'Best score {value}'**
  String recordBestScore(String value);

  /// No description provided for @recordBestScoreTile.
  ///
  /// In en, this message translates to:
  /// **'Best score {score} · Biggest {tile}'**
  String recordBestScoreTile(String score, String tile);

  /// One level in the records line
  ///
  /// In en, this message translates to:
  /// **'{level} {time}'**
  String recordLevelTime(String level, String time);

  /// No description provided for @recordWinsFastest.
  ///
  /// In en, this message translates to:
  /// **'{wins} won · Fastest {time}'**
  String recordWinsFastest(String wins, String time);

  /// No description provided for @recordWinsLosses.
  ///
  /// In en, this message translates to:
  /// **'{wins} won · {losses} lost'**
  String recordWinsLosses(String wins, String losses);

  /// No description provided for @sudokuName.
  ///
  /// In en, this message translates to:
  /// **'Sudoku'**
  String get sudokuName;

  /// No description provided for @sudokuTagline.
  ///
  /// In en, this message translates to:
  /// **'Fill the grid with 1 to 9'**
  String get sudokuTagline;

  /// No description provided for @sudokuRule1.
  ///
  /// In en, this message translates to:
  /// **'Each row, column and bold 3×3 box holds 1 to 9 once.'**
  String get sudokuRule1;

  /// No description provided for @sudokuRule2.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell, then pick a number below.'**
  String get sudokuRule2;

  /// No description provided for @sudokuRule3.
  ///
  /// In en, this message translates to:
  /// **'Turn on notes to write small candidate numbers.'**
  String get sudokuRule3;

  /// No description provided for @sudokuHintEasy.
  ///
  /// In en, this message translates to:
  /// **'Fewer blanks'**
  String get sudokuHintEasy;

  /// No description provided for @sudokuHintNormal.
  ///
  /// In en, this message translates to:
  /// **'Takes some thinking'**
  String get sudokuHintNormal;

  /// No description provided for @sudokuHintHard.
  ///
  /// In en, this message translates to:
  /// **'Takes a long think'**
  String get sudokuHintHard;

  /// No description provided for @blocksName.
  ///
  /// In en, this message translates to:
  /// **'Block Drop'**
  String get blocksName;

  /// No description provided for @blocksTagline.
  ///
  /// In en, this message translates to:
  /// **'Fill rows with falling blocks'**
  String get blocksTagline;

  /// No description provided for @blocksRule1.
  ///
  /// In en, this message translates to:
  /// **'Blocks fall from the top. Move and turn them to fill rows.'**
  String get blocksRule1;

  /// No description provided for @blocksRule2.
  ///
  /// In en, this message translates to:
  /// **'A full row disappears and gives you points.'**
  String get blocksRule2;

  /// No description provided for @blocksRule3.
  ///
  /// In en, this message translates to:
  /// **'The game ends when blocks reach the top.'**
  String get blocksRule3;

  /// No description provided for @minesName.
  ///
  /// In en, this message translates to:
  /// **'Mines'**
  String get minesName;

  /// No description provided for @minesTagline.
  ///
  /// In en, this message translates to:
  /// **'Read numbers, dodge mines'**
  String get minesTagline;

  /// No description provided for @minesRule1.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell to open it. A number shows how many mines touch it.'**
  String get minesRule1;

  /// No description provided for @minesRule2.
  ///
  /// In en, this message translates to:
  /// **'Long-press a cell to put a flag on a mine.'**
  String get minesRule2;

  /// No description provided for @minesRule3.
  ///
  /// In en, this message translates to:
  /// **'Open every safe cell to win.'**
  String get minesRule3;

  /// No description provided for @minesHintEasy.
  ///
  /// In en, this message translates to:
  /// **'9×9, 10 mines'**
  String get minesHintEasy;

  /// No description provided for @minesHintNormal.
  ///
  /// In en, this message translates to:
  /// **'12×12, 24 mines'**
  String get minesHintNormal;

  /// No description provided for @minesHintHard.
  ///
  /// In en, this message translates to:
  /// **'14×14, 36 mines'**
  String get minesHintHard;

  /// No description provided for @mergeName.
  ///
  /// In en, this message translates to:
  /// **'Number Merge'**
  String get mergeName;

  /// No description provided for @mergeTagline.
  ///
  /// In en, this message translates to:
  /// **'Slide and merge numbers'**
  String get mergeTagline;

  /// No description provided for @mergeRule1.
  ///
  /// In en, this message translates to:
  /// **'Swipe to move every tile that way.'**
  String get mergeRule1;

  /// No description provided for @mergeRule2.
  ///
  /// In en, this message translates to:
  /// **'Two equal numbers merge into one.'**
  String get mergeRule2;

  /// No description provided for @mergeRule3.
  ///
  /// In en, this message translates to:
  /// **'The game ends when nothing can move.'**
  String get mergeRule3;

  /// No description provided for @solitaireName.
  ///
  /// In en, this message translates to:
  /// **'Solitaire'**
  String get solitaireName;

  /// No description provided for @solitaireTagline.
  ///
  /// In en, this message translates to:
  /// **'Sort the cards by suit'**
  String get solitaireTagline;

  /// No description provided for @solitaireRule1.
  ///
  /// In en, this message translates to:
  /// **'Build each suit from A to K on the four piles.'**
  String get solitaireRule1;

  /// No description provided for @solitaireRule2.
  ///
  /// In en, this message translates to:
  /// **'In the columns, stack cards one lower in alternating colors.'**
  String get solitaireRule2;

  /// No description provided for @solitaireRule3.
  ///
  /// In en, this message translates to:
  /// **'Tap a card to move it where it can go.'**
  String get solitaireRule3;

  /// No description provided for @omokName.
  ///
  /// In en, this message translates to:
  /// **'Omok'**
  String get omokName;

  /// No description provided for @omokTagline.
  ///
  /// In en, this message translates to:
  /// **'Five in a row vs. computer'**
  String get omokTagline;

  /// No description provided for @omokRule1.
  ///
  /// In en, this message translates to:
  /// **'You play black and go first.'**
  String get omokRule1;

  /// No description provided for @omokRule2.
  ///
  /// In en, this message translates to:
  /// **'Line up five stones in any direction to win.'**
  String get omokRule2;

  /// No description provided for @omokRule3.
  ///
  /// In en, this message translates to:
  /// **'Block the computer before it makes five.'**
  String get omokRule3;

  /// No description provided for @omokHintEasy.
  ///
  /// In en, this message translates to:
  /// **'The computer makes mistakes'**
  String get omokHintEasy;

  /// No description provided for @omokHintNormal.
  ///
  /// In en, this message translates to:
  /// **'The computer looks one move ahead'**
  String get omokHintNormal;

  /// No description provided for @omokHintHard.
  ///
  /// In en, this message translates to:
  /// **'The computer looks two moves ahead'**
  String get omokHintHard;

  /// No description provided for @sudokuHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell, then pick a number'**
  String get sudokuHint;

  /// No description provided for @toolUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get toolUndo;

  /// No description provided for @toolErase.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get toolErase;

  /// No description provided for @toolNotesOff.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get toolNotesOff;

  /// No description provided for @toolNotesOn.
  ///
  /// In en, this message translates to:
  /// **'Notes on'**
  String get toolNotesOn;

  /// No description provided for @sudokuBoard.
  ///
  /// In en, this message translates to:
  /// **'Sudoku board'**
  String get sudokuBoard;

  /// No description provided for @sudokuCellLabel.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {col}, {content}'**
  String sudokuCellLabel(int row, int col, String content);

  /// No description provided for @sudokuCellGiven.
  ///
  /// In en, this message translates to:
  /// **'{digit}, given'**
  String sudokuCellGiven(int digit);

  /// No description provided for @sudokuCellWrong.
  ///
  /// In en, this message translates to:
  /// **'{digit}, wrong'**
  String sudokuCellWrong(int digit);

  /// No description provided for @sudokuCellEmpty.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get sudokuCellEmpty;

  /// No description provided for @sudokuCellNotes.
  ///
  /// In en, this message translates to:
  /// **'empty, notes {notes}'**
  String sudokuCellNotes(String notes);

  /// No description provided for @sudokuEnterDigit.
  ///
  /// In en, this message translates to:
  /// **'Enter {digit}'**
  String sudokuEnterDigit(int digit);

  /// No description provided for @sudokuNoteDigit.
  ///
  /// In en, this message translates to:
  /// **'Note {digit}'**
  String sudokuNoteDigit(int digit);

  /// No description provided for @blocksNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get blocksNext;

  /// No description provided for @blocksScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get blocksScore;

  /// No description provided for @blocksLines.
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get blocksLines;

  /// No description provided for @blocksLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get blocksLevel;

  /// No description provided for @blocksLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get blocksLeft;

  /// No description provided for @blocksRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get blocksRotate;

  /// No description provided for @blocksRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get blocksRight;

  /// No description provided for @blocksSoftDrop.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get blocksSoftDrop;

  /// No description provided for @blocksHardDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get blocksHardDrop;

  /// No description provided for @blocksHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe or tap the board to play'**
  String get blocksHint;

  /// No description provided for @blocksBoard.
  ///
  /// In en, this message translates to:
  /// **'Block board'**
  String get blocksBoard;

  /// Line under the score on the block game result card
  ///
  /// In en, this message translates to:
  /// **'Best {best} · Lines {lines}'**
  String blocksResultDetail(String best, String lines);

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get playAgain;

  /// No description provided for @minesLeftInfo.
  ///
  /// In en, this message translates to:
  /// **'Mines left {count}'**
  String minesLeftInfo(int count);

  /// No description provided for @minesModeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get minesModeOpen;

  /// No description provided for @minesModeFlag.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get minesModeFlag;

  /// No description provided for @minesHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press to flag. Your first tap is always safe.'**
  String get minesHint;

  /// No description provided for @minesHintFlag.
  ///
  /// In en, this message translates to:
  /// **'Tap to flag, long-press to open.'**
  String get minesHintFlag;

  /// No description provided for @minesBoard.
  ///
  /// In en, this message translates to:
  /// **'Mine board'**
  String get minesBoard;

  /// No description provided for @minesCellLabel.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {col}, {content}'**
  String minesCellLabel(int row, int col, String content);

  /// No description provided for @minesCellClosed.
  ///
  /// In en, this message translates to:
  /// **'closed'**
  String get minesCellClosed;

  /// No description provided for @minesCellFlagged.
  ///
  /// In en, this message translates to:
  /// **'flagged'**
  String get minesCellFlagged;

  /// No description provided for @minesCellEmpty.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get minesCellEmpty;

  /// No description provided for @minesCellNumber.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String minesCellNumber(int count);

  /// No description provided for @minesCellMine.
  ///
  /// In en, this message translates to:
  /// **'mine'**
  String get minesCellMine;

  /// No description provided for @minesCellExploded.
  ///
  /// In en, this message translates to:
  /// **'exploded mine'**
  String get minesCellExploded;

  /// No description provided for @minesCellWrongFlag.
  ///
  /// In en, this message translates to:
  /// **'wrong flag'**
  String get minesCellWrongFlag;

  /// No description provided for @mergeScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get mergeScore;

  /// No description provided for @mergeBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get mergeBest;

  /// No description provided for @mergeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe to merge equal numbers'**
  String get mergeHint;

  /// No description provided for @mergeBoard.
  ///
  /// In en, this message translates to:
  /// **'Number board'**
  String get mergeBoard;

  /// No description provided for @mergeEmpty.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get mergeEmpty;

  /// No description provided for @mergeRowValue.
  ///
  /// In en, this message translates to:
  /// **'Row {row}: {cells}'**
  String mergeRowValue(int row, String cells);

  /// No description provided for @mergeSlideLeft.
  ///
  /// In en, this message translates to:
  /// **'Slide left'**
  String get mergeSlideLeft;

  /// No description provided for @mergeSlideRight.
  ///
  /// In en, this message translates to:
  /// **'Slide right'**
  String get mergeSlideRight;

  /// No description provided for @mergeSlideUp.
  ///
  /// In en, this message translates to:
  /// **'Slide up'**
  String get mergeSlideUp;

  /// No description provided for @mergeSlideDown.
  ///
  /// In en, this message translates to:
  /// **'Slide down'**
  String get mergeSlideDown;

  /// No description provided for @mergeTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'Target number reached'**
  String get mergeTargetTitle;

  /// No description provided for @mergeTargetDetail.
  ///
  /// In en, this message translates to:
  /// **'Keep going for a bigger number'**
  String get mergeTargetDetail;

  /// No description provided for @mergeEndHere.
  ///
  /// In en, this message translates to:
  /// **'End here'**
  String get mergeEndHere;

  /// No description provided for @mergeResultDetail.
  ///
  /// In en, this message translates to:
  /// **'Best {best} · Top tile {tile}'**
  String mergeResultDetail(String best, String tile);

  /// No description provided for @solitaireMoves.
  ///
  /// In en, this message translates to:
  /// **'Moves {count}'**
  String solitaireMoves(int count);

  /// No description provided for @solitaireHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a card to move it where it can go'**
  String get solitaireHint;

  /// No description provided for @solitaireAutoFinish.
  ///
  /// In en, this message translates to:
  /// **'Auto finish'**
  String get solitaireAutoFinish;

  /// No description provided for @solitaireBoard.
  ///
  /// In en, this message translates to:
  /// **'Card table'**
  String get solitaireBoard;

  /// No description provided for @solitaireStock.
  ///
  /// In en, this message translates to:
  /// **'Stock, {count, plural, =1{1 card} other{{count} cards}}'**
  String solitaireStock(int count);

  /// No description provided for @solitaireRecycle.
  ///
  /// In en, this message translates to:
  /// **'Turn the stock over'**
  String get solitaireRecycle;

  /// No description provided for @solitaireWaste.
  ///
  /// In en, this message translates to:
  /// **'Waste'**
  String get solitaireWaste;

  /// No description provided for @solitaireFoundation.
  ///
  /// In en, this message translates to:
  /// **'{suit} pile, {card}'**
  String solitaireFoundation(String suit, String card);

  /// No description provided for @solitaireFoundationEmpty.
  ///
  /// In en, this message translates to:
  /// **'{suit} pile, empty'**
  String solitaireFoundationEmpty(String suit);

  /// No description provided for @solitaireColumnEmpty.
  ///
  /// In en, this message translates to:
  /// **'Column {col}, empty'**
  String solitaireColumnEmpty(int col);

  /// No description provided for @solitaireFaceDown.
  ///
  /// In en, this message translates to:
  /// **'Face-down card'**
  String get solitaireFaceDown;

  /// No description provided for @solitaireCard.
  ///
  /// In en, this message translates to:
  /// **'{rank} of {suit}'**
  String solitaireCard(String rank, String suit);

  /// No description provided for @suitHeart.
  ///
  /// In en, this message translates to:
  /// **'hearts'**
  String get suitHeart;

  /// No description provided for @suitSpade.
  ///
  /// In en, this message translates to:
  /// **'spades'**
  String get suitSpade;

  /// No description provided for @suitDiamond.
  ///
  /// In en, this message translates to:
  /// **'diamonds'**
  String get suitDiamond;

  /// No description provided for @suitClub.
  ///
  /// In en, this message translates to:
  /// **'clubs'**
  String get suitClub;

  /// No description provided for @rankAce.
  ///
  /// In en, this message translates to:
  /// **'Ace'**
  String get rankAce;

  /// No description provided for @rankJack.
  ///
  /// In en, this message translates to:
  /// **'Jack'**
  String get rankJack;

  /// No description provided for @rankQueen.
  ///
  /// In en, this message translates to:
  /// **'Queen'**
  String get rankQueen;

  /// No description provided for @rankKing.
  ///
  /// In en, this message translates to:
  /// **'King'**
  String get rankKing;

  /// No description provided for @solitaireResultDetail.
  ///
  /// In en, this message translates to:
  /// **'Moves {moves} · Fastest {best}'**
  String solitaireResultDetail(String moves, String best);

  /// No description provided for @omokMe.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get omokMe;

  /// No description provided for @omokComputer.
  ///
  /// In en, this message translates to:
  /// **'Computer · {level}'**
  String omokComputer(String level);

  /// No description provided for @omokYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get omokYourTurn;

  /// No description provided for @omokThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get omokThinking;

  /// No description provided for @omokHint.
  ///
  /// In en, this message translates to:
  /// **'Get five in a row first to win'**
  String get omokHint;

  /// No description provided for @omokHintConfirm.
  ///
  /// In en, this message translates to:
  /// **'Tap again to place'**
  String get omokHintConfirm;

  /// No description provided for @omokBoard.
  ///
  /// In en, this message translates to:
  /// **'Omok board'**
  String get omokBoard;

  /// No description provided for @omokPointLabel.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {col}, {content}'**
  String omokPointLabel(int row, int col, String content);

  /// No description provided for @omokPointEmpty.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get omokPointEmpty;

  /// No description provided for @omokPointBlack.
  ///
  /// In en, this message translates to:
  /// **'black stone'**
  String get omokPointBlack;

  /// No description provided for @omokPointWhite.
  ///
  /// In en, this message translates to:
  /// **'white stone'**
  String get omokPointWhite;

  /// No description provided for @omokPointLast.
  ///
  /// In en, this message translates to:
  /// **'{content}, last move'**
  String omokPointLast(String content);

  /// No description provided for @finaleName.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get finaleName;

  /// No description provided for @finaleTagline.
  ///
  /// In en, this message translates to:
  /// **'Each door, a new game'**
  String get finaleTagline;

  /// No description provided for @finaleRule1.
  ///
  /// In en, this message translates to:
  /// **'Go through the shining door and a different game begins. The order is shuffled every lap.'**
  String get finaleRule1;

  /// No description provided for @finaleRule2.
  ///
  /// In en, this message translates to:
  /// **'Seven doors and the last board make one lap. There are five laps, and each adds a new rule.'**
  String get finaleRule2;

  /// No description provided for @finaleRule3.
  ///
  /// In en, this message translates to:
  /// **'If you get caught, you start again from the same stage. The first 5 seconds are practice.'**
  String get finaleRule3;

  /// No description provided for @finaleReached.
  ///
  /// In en, this message translates to:
  /// **'Reached lap {lap}, stage {stage}'**
  String finaleReached(int lap, int stage);

  /// No description provided for @finaleReachedLast.
  ///
  /// In en, this message translates to:
  /// **'Reached lap {lap}, the last board'**
  String finaleReachedLast(int lap);

  /// No description provided for @finaleFarthest.
  ///
  /// In en, this message translates to:
  /// **'Farthest: lap {lap}, stage {stage}'**
  String finaleFarthest(int lap, int stage);

  /// No description provided for @finaleFarthestLast.
  ///
  /// In en, this message translates to:
  /// **'Farthest: lap {lap}, the last board'**
  String finaleFarthestLast(int lap);

  /// No description provided for @finaleLapTime.
  ///
  /// In en, this message translates to:
  /// **'Lap {lap} {time}'**
  String finaleLapTime(int lap, String time);

  /// No description provided for @progressStage.
  ///
  /// In en, this message translates to:
  /// **'Lap {lap}, stage {stage}'**
  String progressStage(int lap, int stage);

  /// No description provided for @progressStageLast.
  ///
  /// In en, this message translates to:
  /// **'Lap {lap}, last board'**
  String progressStageLast(int lap);

  /// No description provided for @finaleBlocks.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get finaleBlocks;

  /// No description provided for @finaleSudoku.
  ///
  /// In en, this message translates to:
  /// **'Sudoku'**
  String get finaleSudoku;

  /// No description provided for @finaleMines.
  ///
  /// In en, this message translates to:
  /// **'Mines'**
  String get finaleMines;

  /// No description provided for @finaleMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get finaleMerge;

  /// No description provided for @finaleCards.
  ///
  /// In en, this message translates to:
  /// **'Solitaire'**
  String get finaleCards;

  /// No description provided for @finaleOmok.
  ///
  /// In en, this message translates to:
  /// **'Omok'**
  String get finaleOmok;

  /// No description provided for @finalePlane.
  ///
  /// In en, this message translates to:
  /// **'Plane'**
  String get finalePlane;

  /// No description provided for @finaleLast.
  ///
  /// In en, this message translates to:
  /// **'The last board'**
  String get finaleLast;

  /// No description provided for @finaleBlocksGuide.
  ///
  /// In en, this message translates to:
  /// **'Hold the left or right side to move'**
  String get finaleBlocksGuide;

  /// No description provided for @finaleSudokuGuide.
  ///
  /// In en, this message translates to:
  /// **'Swipe to run. The dark fills your path'**
  String get finaleSudokuGuide;

  /// No description provided for @finaleMinesGuide.
  ///
  /// In en, this message translates to:
  /// **'Slide to scan, tap a safe square to walk'**
  String get finaleMinesGuide;

  /// No description provided for @finaleMergeGuide.
  ///
  /// In en, this message translates to:
  /// **'Swipe to run. Merge equals, avoid bigger ones'**
  String get finaleMergeGuide;

  /// No description provided for @finaleCardsGuide.
  ///
  /// In en, this message translates to:
  /// **'Tap left or right. Alternate red and black'**
  String get finaleCardsGuide;

  /// No description provided for @finaleOmokGuide.
  ///
  /// In en, this message translates to:
  /// **'Pull and let go to bump. Fall off and it ends'**
  String get finaleOmokGuide;

  /// No description provided for @finalePlaneGuide.
  ///
  /// In en, this message translates to:
  /// **'Slide to steer. Dodge until the door'**
  String get finalePlaneGuide;

  /// No description provided for @finaleLastGuide.
  ///
  /// In en, this message translates to:
  /// **'Touch the floor to walk. Hide under the light'**
  String get finaleLastGuide;

  /// No description provided for @finaleBlocksLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: blocks fly in from the sides too'**
  String get finaleBlocksLap2;

  /// No description provided for @finaleBlocksLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: the left and right edges connect'**
  String get finaleBlocksLap3;

  /// No description provided for @finaleBlocksLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: a bigger board, a farther door'**
  String get finaleBlocksLap4;

  /// No description provided for @finaleBlocksLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: the biggest board, more blocks at once'**
  String get finaleBlocksLap5;

  /// No description provided for @finaleSudokuLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: walls move and paths change'**
  String get finaleSudokuLap2;

  /// No description provided for @finaleSudokuLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: you only see around you'**
  String get finaleSudokuLap3;

  /// No description provided for @finaleSudokuLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: the maze is bigger than the screen'**
  String get finaleSudokuLap4;

  /// No description provided for @finaleSudokuLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: the biggest maze, seen only around you'**
  String get finaleSudokuLap5;

  /// No description provided for @finaleMinesLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: 18 squares, in the fog'**
  String get finaleMinesLap2;

  /// No description provided for @finaleMinesLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: 24 squares, and mines walk'**
  String get finaleMinesLap3;

  /// No description provided for @finaleMinesLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: 28 squares, seven lanes wide'**
  String get finaleMinesLap4;

  /// No description provided for @finaleMinesLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: 32 squares, and what you scan fades'**
  String get finaleMinesLap5;

  /// No description provided for @finaleMergeLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: make 128. Big numbers merge too'**
  String get finaleMergeLap2;

  /// No description provided for @finaleMergeLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: make 256. Some squares halve you'**
  String get finaleMergeLap3;

  /// No description provided for @finaleMergeLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: make 512. The halving squares move'**
  String get finaleMergeLap4;

  /// No description provided for @finaleMergeLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: make 1024. The door moves'**
  String get finaleMergeLap5;

  /// No description provided for @finaleCardsLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: numbers must go down by one'**
  String get finaleCardsLap2;

  /// No description provided for @finaleCardsLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: two walk together, floor and ceiling'**
  String get finaleCardsLap3;

  /// No description provided for @finaleCardsLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: when the arrow points up, go up by one'**
  String get finaleCardsLap4;

  /// No description provided for @finaleCardsLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: two walk together, following the arrow'**
  String get finaleCardsLap5;

  /// No description provided for @finaleOmokLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: 12 stones, two at a time'**
  String get finaleOmokLap2;

  /// No description provided for @finaleOmokLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: 16 stones on a tilting board'**
  String get finaleOmokLap3;

  /// No description provided for @finaleOmokLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: 20 stones, and dark ones are heavy'**
  String get finaleOmokLap4;

  /// No description provided for @finaleOmokLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: 24 stones that charge without rest'**
  String get finaleOmokLap5;

  /// No description provided for @finaleOmokFive.
  ///
  /// In en, this message translates to:
  /// **'Five stones in a row also end it.'**
  String get finaleOmokFive;

  /// No description provided for @finalePlaneLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: 45 seconds, through clouds'**
  String get finalePlaneLap2;

  /// No description provided for @finalePlaneLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: 60 seconds. Leave the red circle'**
  String get finalePlaneLap3;

  /// No description provided for @finalePlaneLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: 65 seconds, with side winds'**
  String get finalePlaneLap4;

  /// No description provided for @finalePlaneLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: 75 seconds. The red circle never rests'**
  String get finalePlaneLap5;

  /// No description provided for @finaleLastLap2.
  ///
  /// In en, this message translates to:
  /// **'New rule: the empty square moves'**
  String get finaleLastLap2;

  /// No description provided for @finaleLastLap3.
  ///
  /// In en, this message translates to:
  /// **'New rule: one of two squares closes'**
  String get finaleLastLap3;

  /// No description provided for @finaleLastLap4.
  ///
  /// In en, this message translates to:
  /// **'New rule: four falls. They move, then one closes'**
  String get finaleLastLap4;

  /// No description provided for @finaleLastLap5.
  ///
  /// In en, this message translates to:
  /// **'New rule: five falls. The light goes out, so remember'**
  String get finaleLastLap5;

  /// No description provided for @finaleBlocksStatus.
  ///
  /// In en, this message translates to:
  /// **'Climb to the door at the top right'**
  String get finaleBlocksStatus;

  /// No description provided for @finaleSudokuStatus.
  ///
  /// In en, this message translates to:
  /// **'The door is at the top right'**
  String get finaleSudokuStatus;

  /// No description provided for @finaleMinesStatus.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 square to the door} other{{count} squares to the door}}'**
  String finaleMinesStatus(int count);

  /// No description provided for @finaleMergeStatus.
  ///
  /// In en, this message translates to:
  /// **'Make {goal} to open the door'**
  String finaleMergeStatus(int goal);

  /// No description provided for @finaleCardsStatus.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card left} other{{count} cards left}}'**
  String finaleCardsStatus(int count);

  /// No description provided for @finaleOmokStatus.
  ///
  /// In en, this message translates to:
  /// **'Stones knocked off {done} / {goal}'**
  String finaleOmokStatus(int done, int goal);

  /// No description provided for @finalePlaneStatus.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 second to the door} other{{count} seconds to the door}}'**
  String finalePlaneStatus(int count);

  /// No description provided for @finaleLastStatus.
  ///
  /// In en, this message translates to:
  /// **'{done} / {goal}'**
  String finaleLastStatus(int done, int goal);

  /// No description provided for @finaleOpenStatus.
  ///
  /// In en, this message translates to:
  /// **'The door is open'**
  String get finaleOpenStatus;

  /// No description provided for @finaleDoorGuide.
  ///
  /// In en, this message translates to:
  /// **'You can\'t be hurt while it turns'**
  String get finaleDoorGuide;

  /// No description provided for @finaleProgress.
  ///
  /// In en, this message translates to:
  /// **'Stage {stage} of 7, lap {lap}'**
  String finaleProgress(int stage, int lap);

  /// No description provided for @finaleRetry.
  ///
  /// In en, this message translates to:
  /// **'Try this stage again'**
  String get finaleRetry;

  /// No description provided for @finaleCaught.
  ///
  /// In en, this message translates to:
  /// **'Caught'**
  String get finaleCaught;

  /// No description provided for @finaleLapDone.
  ///
  /// In en, this message translates to:
  /// **'Lap {lap} complete'**
  String finaleLapDone(int lap);

  /// No description provided for @finaleBest.
  ///
  /// In en, this message translates to:
  /// **'Fastest {time}'**
  String finaleBest(String time);

  /// No description provided for @finaleNextRules.
  ///
  /// In en, this message translates to:
  /// **'A new rule appears in every stage of lap {lap}'**
  String finaleNextRules(int lap);

  /// No description provided for @finaleStartLap.
  ///
  /// In en, this message translates to:
  /// **'Start lap {lap}'**
  String finaleStartLap(int lap);

  /// No description provided for @finaleAllDone.
  ///
  /// In en, this message translates to:
  /// **'You can now pick any stage'**
  String get finaleAllDone;

  /// No description provided for @finalePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a stage'**
  String get finalePick;

  /// No description provided for @finalePickLap.
  ///
  /// In en, this message translates to:
  /// **'Lap {lap}'**
  String finalePickLap(int lap);

  /// No description provided for @finaleFromStart.
  ///
  /// In en, this message translates to:
  /// **'Start from lap 1'**
  String get finaleFromStart;

  /// No description provided for @shooterName.
  ///
  /// In en, this message translates to:
  /// **'Plane Shooter'**
  String get shooterName;

  /// No description provided for @shooterTagline.
  ///
  /// In en, this message translates to:
  /// **'Dodge shots, hit planes'**
  String get shooterTagline;

  /// No description provided for @shooterRule1.
  ///
  /// In en, this message translates to:
  /// **'Slide to move your plane. It shoots by itself.'**
  String get shooterRule1;

  /// No description provided for @shooterRule2.
  ///
  /// In en, this message translates to:
  /// **'Avoid red shots and planes. Three hits and it is over.'**
  String get shooterRule2;

  /// No description provided for @shooterRule3.
  ///
  /// In en, this message translates to:
  /// **'In danger, tap the bomb to clear all red shots.'**
  String get shooterRule3;

  /// No description provided for @shooterScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get shooterScore;

  /// No description provided for @shooterStage.
  ///
  /// In en, this message translates to:
  /// **'Stage {stage}'**
  String shooterStage(String stage);

  /// No description provided for @shooterStageBoss.
  ///
  /// In en, this message translates to:
  /// **'Stage {stage} · Boss'**
  String shooterStageBoss(String stage);

  /// No description provided for @shooterPlanes.
  ///
  /// In en, this message translates to:
  /// **'Planes left'**
  String get shooterPlanes;

  /// No description provided for @shooterPlanesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 plane left} other{{count} planes left}}'**
  String shooterPlanesCount(int count);

  /// No description provided for @shooterBomb.
  ///
  /// In en, this message translates to:
  /// **'Bomb {count}'**
  String shooterBomb(int count);

  /// No description provided for @shooterHint.
  ///
  /// In en, this message translates to:
  /// **'Slide anywhere to fly'**
  String get shooterHint;

  /// No description provided for @shooterBoard.
  ///
  /// In en, this message translates to:
  /// **'Sky board'**
  String get shooterBoard;

  /// No description provided for @shooterResultDetail.
  ///
  /// In en, this message translates to:
  /// **'Best {best} · Stage {stage}'**
  String shooterResultDetail(String best, String stage);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
