import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/difficulty.dart';
import '../../core/format.dart';
import '../../core/game_clock.dart';
import '../../core/game_id.dart';
import '../../core/records.dart';
import '../../core/save_store.dart';
import '../../core/sound.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/result_dialog.dart';
import '../../widgets/impact.dart';
import '../../widgets/tool_button.dart';
import '../registry.dart';
import 'sudoku_board.dart';
import 'sudoku_engine.dart';
import 'sudoku_generator.dart';

/// 스도쿠 화면(Figma 10).
class SudokuPage extends StatefulWidget {
  const SudokuPage({
    super.key,
    required this.launch,
    this.generate = generateSudoku,
    this.random,
  });

  final GameLaunch launch;

  /// 퍼즐 만들기(테스트에서 고정 퍼즐로 바꿔 끼운다).
  final SudokuGenerator generate;

  /// 퍼즐 seed를 뽑을 무작위(테스트 주입). null이면 `Random()`.
  final Random? random;

  @override
  State<SudokuPage> createState() => SudokuPageState();
}

/// 판 아래 도구 줄·숫자판의 고정 높이(판 크기 계산용).
const double _toolsGap = 22;
const double _padGap = 29;
const double _padHeight = 56;

class SudokuPageState extends State<SudokuPage> {
  late SudokuEngine engine;
  late GameClock clock;
  late Difficulty difficulty;
  bool isOver = false;
  late final Random _seeds = widget.random ?? Random();

  @override
  void initState() {
    super.initState();
    switch (widget.launch) {
      case NewGame(:final difficulty):
        _start(difficulty ?? Difficulty.normal);
        _afterFrame(_save);
      case ResumeGame(:final save):
        final restored = SudokuEngine.fromJson(save.state);
        difficulty = save.difficulty ?? Difficulty.normal;
        if (restored == null) {
          // 손상된 저장: 지우고 같은 난이도의 새 판으로.
          _start(difficulty);
          _afterFrame(() async {
            await _scope.saves.delete(GameId.sudoku);
            await _save();
          });
        } else {
          engine = restored;
          clock = GameClock(initialMs: save.elapsedMs)..start();
        }
    }
  }

  void _afterFrame(Future<void> Function() action) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(action());
    });
  }

  /// 새 판(시계도 새로). 옛 시계는 부른 쪽이 정리한다.
  void _start(Difficulty d) {
    difficulty = d;
    final seed = _seeds.nextInt(1 << 32);
    engine = SudokuEngine(widget.generate(d, Random(seed)));
    clock = GameClock()..start();
    isOver = false;
  }

  void _newGame(Difficulty? d) {
    final old = clock;
    setState(() => _start(d ?? difficulty));
    old.dispose();
    unawaited(_save());
  }

  @override
  void dispose() {
    clock.dispose();
    _impact.dispose();
    super.dispose();
  }

  AppScope get _scope => AppScope.of(context);

  final Impact _impact = Impact();

  Future<void> _save() async {
    if (isOver || !mounted) return;
    await _scope.saves.save(
      SavedGame(
        game: GameId.sudoku,
        difficulty: difficulty,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.cellsLeft, engine.emptyCount),
        state: engine.toJson(),
      ),
    );
  }

  // ---- 입력 ----

  void _select(int i) {
    if (isOver) return;
    _scope.feedback.tap();
    setState(() => engine.select(i));
  }

  void _digit(int d) {
    if (isOver) return;
    final notes = engine.notesMode;
    if (!notes && engine.isDigitDone(d)) return;
    if (!engine.input(d)) return;
    final feedback = _scope.feedback;
    if (notes || engine.valueAt(engine.selected) == 0) {
      // 메모를 적거나, 같은 숫자를 또 눌러 지웠다.
      feedback.tap();
    } else if (engine.isWrong(engine.selected)) {
      feedback.error(Sfx.wrong);
      _impact.hit(5, 0);
    } else if (engine.isSolved) {
      // 끝났을 때의 소리는 [_finish]가 낸다.
      feedback.place(null);
    } else {
      feedback.place(
        engine.isLineDone(engine.selected) ? Sfx.line : Sfx.number,
      );
    }
    _changed();
  }

  void _erase() {
    if (isOver || !engine.erase()) return;
    _scope.feedback.tap();
    _changed();
  }

  void _undo() {
    if (isOver || !engine.undo()) return;
    _scope.feedback.tap(Sfx.back);
    _changed();
  }

  void _toggleNotes() {
    if (isOver) return;
    _scope.feedback.tap();
    setState(engine.toggleNotesMode);
  }

  /// 판이 바뀐 뒤: 다 풀었으면 끝, 아니면 저장.
  void _changed() {
    if (engine.isSolved) {
      unawaited(_finish());
      return;
    }
    setState(() {});
    unawaited(_save());
  }

  Future<void> _finish() async {
    clock.pause();
    setState(() => isOver = true);
    _scope.feedback.success();
    final elapsed = clock.elapsedMs;
    final choice = await finishGame(
      context,
      clock: clock,
      result: GameResult(
        game: GameId.sudoku,
        difficulty: difficulty,
        outcome: GameOutcome.won,
        elapsedMs: elapsed,
      ),
      title: AppLocalizations.of(context).resultSolved,
      headline: formatClock(elapsed),
    );
    if (!mounted) return;
    if (choice.action == ResultAction.home) {
      Navigator.of(context).pop();
    } else {
      _newGame(choice.difficulty);
    }
  }

  // ---- 키보드 ----

  static final Map<LogicalKeyboardKey, int> _digitKeys = {
    LogicalKeyboardKey.digit1: 1,
    LogicalKeyboardKey.digit2: 2,
    LogicalKeyboardKey.digit3: 3,
    LogicalKeyboardKey.digit4: 4,
    LogicalKeyboardKey.digit5: 5,
    LogicalKeyboardKey.digit6: 6,
    LogicalKeyboardKey.digit7: 7,
    LogicalKeyboardKey.digit8: 8,
    LogicalKeyboardKey.digit9: 9,
    LogicalKeyboardKey.numpad1: 1,
    LogicalKeyboardKey.numpad2: 2,
    LogicalKeyboardKey.numpad3: 3,
    LogicalKeyboardKey.numpad4: 4,
    LogicalKeyboardKey.numpad5: 5,
    LogicalKeyboardKey.numpad6: 6,
    LogicalKeyboardKey.numpad7: 7,
    LogicalKeyboardKey.numpad8: 8,
    LogicalKeyboardKey.numpad9: 9,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || isOver) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final sel = engine.selected;
    final r = sel ~/ 9, c = sel % 9;
    int? move;
    if (key == LogicalKeyboardKey.arrowUp) {
      move = r > 0 ? sel - 9 : sel;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      move = r < 8 ? sel + 9 : sel;
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      move = c > 0 ? sel - 1 : sel;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      move = c < 8 ? sel + 1 : sel;
    }
    if (move != null) {
      if (move != sel) _select(move);
      return KeyEventResult.handled;
    }
    if (event is KeyRepeatEvent) return KeyEventResult.ignored;
    final d = _digitKeys[key];
    if (d != null) {
      _digit(d);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.delete) {
      _erase();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---- 화면 ----

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final game = _scope.gameOf(GameId.sudoku);
    return GameScaffold(
      game: game,
      clock: clock,
      infoLeft: difficultyLabel(l, difficulty),
      difficulty: difficulty,
      hint: l.sudokuHint,
      isOver: isOver,
      onSave: _save,
      onNewGame: _newGame,
      board: Flexible(
        child: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: LayoutBuilder(builder: _layout),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final l = AppLocalizations.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    // 도구 버튼 높이: 위 6 + 아이콘 24 + 사이 6 + 글자(14) + 아래 6, 최소 62.
    final toolHeight = max(62.0, 42 + scaler.scale(14));
    final below = _toolsGap + toolHeight + _padGap + _padHeight;
    // 한 변은 9의 배수(칸이 정수 크기라 선이 또렷하다). 393 폭에서 360.
    final fit = min(constraints.maxWidth - 32, constraints.maxHeight - below);
    final side = max(0, fit ~/ 9 * 9).toDouble();
    final cell = side / 9;
    final canPlay = !isOver;
    final notes = engine.notesMode;
    Widget tool(IconData icon, bool enabled) => Icon(
      icon,
      size: 24,
      color: enabled ? GameColors.ink : GameColors.border,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ImpactBox(
          impact: _impact,
          child: SudokuBoard(
            engine: engine,
            side: side,
            onTapCell: canPlay ? _select : null,
          ),
        ),
        const SizedBox(height: _toolsGap),
        // 글자가 아주 크면(예: 2배) 세 버튼이 폭을 넘지 않게 줄인다.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ToolButton(
                key: const ValueKey('sudoku-undo'),
                icon: tool(Icons.undo, canPlay && engine.canUndo),
                label: l.toolUndo,
                onPressed: canPlay && engine.canUndo ? _undo : null,
              ),
              const SizedBox(width: 42),
              ToolButton(
                key: const ValueKey('sudoku-erase'),
                icon: tool(
                  Icons.backspace_outlined,
                  canPlay && engine.canErase,
                ),
                label: l.toolErase,
                onPressed: canPlay && engine.canErase ? _erase : null,
              ),
              const SizedBox(width: 42),
              ToolButton(
                key: const ValueKey('sudoku-notes'),
                icon: tool(Icons.edit_outlined, canPlay),
                label: notes ? l.toolNotesOn : l.toolNotesOff,
                active: notes,
                toggled: notes,
                onPressed: canPlay ? _toggleNotes : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: _padGap),
        NumberPad(
          cell: cell,
          isDone: engine.isDigitDone,
          notesMode: notes,
          onDigit: canPlay ? _digit : null,
        ),
      ],
    );
  }
}
