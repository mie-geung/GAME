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
import '../../widgets/game_icons.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/impact.dart';
import '../../widgets/result_dialog.dart';
import '../registry.dart';
import 'mines_board.dart';
import 'mines_engine.dart';

/// 지뢰 찾기 화면(Figma 12).
class MinesPage extends StatefulWidget {
  const MinesPage({super.key, required this.launch, this.random});

  final GameLaunch launch;

  /// 지뢰 배치용 무작위(테스트에서 `Random(seed)` 주입). null이면 `Random()`.
  final Random? random;

  @override
  State<MinesPage> createState() => MinesPageState();
}

/// 판이 끝나고 결과 카드를 띄우기까지 판을 보여 주는 시간.
const Duration minesResultDelay = Duration(milliseconds: 600);

/// 판과 모드 토글 사이.
const double _toggleGap = 29;

class MinesPageState extends State<MinesPage> {
  late MinesEngine engine;
  late GameClock clock;
  late Difficulty difficulty;
  bool isOver = false;

  late final Random _random = widget.random ?? Random();
  final GlobalKey<GameScaffoldState> _scaffoldKey = GlobalKey();

  /// 결과 카드를 띄울 타이머(판을 잠깐 보여 준 뒤).
  final Impact _impact = Impact();
  int _touched = 0;
  Timer? _resultTimer;

  /// 결과 카드 전에 페이지가 닫히면 기록만 넣기 위해 들고 있는 결과.
  GameResult? _pendingResult;
  RecordsStore? _records;

  @override
  void initState() {
    super.initState();
    switch (widget.launch) {
      case NewGame(:final difficulty):
        _start(difficulty ?? Difficulty.normal);
      case ResumeGame(:final save):
        difficulty = save.difficulty ?? Difficulty.normal;
        final restored = MinesEngine.fromJson(
          save.state,
          difficulty: difficulty,
          random: _random,
        );
        if (restored == null) {
          // 손상된 저장: 지우고 같은 난이도의 새 판으로(첫 탭 전이라 저장 없음).
          _start(difficulty);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_scope.saves.delete(GameId.mines));
          });
        } else {
          engine = restored;
          // 이어 하는 판은 늘 시작된 판이라 시계가 바로 돈다.
          clock = GameClock(initialMs: save.elapsedMs)..start();
        }
    }
  }

  /// 새 판(시계는 만들기만 하고 첫 열기에서 시작). 옛 시계는 부른 쪽이 정리한다.
  void _start(Difficulty d) {
    difficulty = d;
    engine = MinesEngine(d, random: _random);
    clock = GameClock();
    isOver = false;
    _resultTimer?.cancel();
    _resultTimer = null;
    _pendingResult = null;
  }

  void _newGame(Difficulty? d) {
    final old = clock;
    setState(() => _start(d ?? difficulty));
    old.dispose();
    // 첫 탭 전이므로 옛 저장을 지운다.
    unawaited(_save());
  }

  @override
  void dispose() {
    _resultTimer?.cancel();
    // 결과 카드 전에 나갔으면 기록만 넣는다(저장은 이미 지웠다).
    final pending = _pendingResult;
    if (pending != null) {
      unawaited(_records?.submit(pending, perDifficulty: true));
    }
    clock.dispose();
    _impact.dispose();
    super.dispose();
  }

  AppScope get _scope => AppScope.of(context);

  bool get _routeActive => ModalRoute.of(context)?.isActive ?? true;

  bool get _routeCurrent => ModalRoute.of(context)?.isCurrent ?? true;

  Future<void> _save() async {
    if (isOver || !mounted) return;
    final saves = _scope.saves;
    if (!engine.started) {
      await saves.delete(GameId.mines);
      return;
    }
    await saves.save(
      SavedGame(
        game: GameId.mines,
        difficulty: difficulty,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(
          ProgressKind.minesLeft,
          max(0, engine.minesLeft),
        ),
        state: engine.toJson(),
      ),
    );
  }

  // ---- 입력 ----

  void _open(int i) {
    if (!engine.open(i)) return;
    if (!clock.isRunning && !engine.isOver) clock.start();
    _openCue();
    _changed();
  }

  /// 칸을 연 소리. 판이 끝났으면 그 소리는 [_end]가 낸다.
  void _openCue() => _scope.feedback.tap(engine.isOver ? null : Sfx.open);

  void _chord(int i) {
    if (!engine.chord(i)) return;
    _openCue();
    _changed();
  }

  void _flag(int i) {
    if (!engine.toggleFlag(i)) return;
    _scope.feedback.place(Sfx.flag);
    _changed();
  }

  /// 칸 탭: 열린 숫자 칸이면 코드, 아니면 지금 모드의 동작.
  void tapCell(int i) {
    if (isOver) return;
    _touched = i;
    if (engine.isOpen(i)) {
      _chord(i);
    } else if (engine.flagMode) {
      _flag(i);
    } else if (!engine.isFlagged(i)) {
      _open(i);
    }
  }

  /// 칸 길게 누르기: 지금 모드의 반대 동작. 열린 칸은 무시.
  void longPressCell(int i) {
    if (isOver || engine.isOpen(i)) return;
    _touched = i;
    if (engine.flagMode) {
      if (!engine.isFlagged(i)) _open(i);
    } else {
      _flag(i);
    }
  }

  void _setMode(bool flag) {
    if (isOver || engine.flagMode == flag) return;
    _scope.feedback.tap();
    setState(() => engine.setFlagMode(flag));
    unawaited(_save());
  }

  void _changed() {
    if (engine.isOver) {
      _end();
      return;
    }
    setState(() {});
    unawaited(_save());
  }

  /// 판이 끝남: 입력·자동 저장을 막고, 판을 보여 준 뒤 결과 카드.
  void _end() {
    clock.pause();
    final won = engine.status == MinesStatus.won;
    final scope = _scope;
    if (won) {
      scope.feedback.success();
    } else {
      scope.feedback.error(Sfx.mine);
      _impact.hit(5, 9);
    }
    setState(() => isOver = true);
    _records = scope.records;
    _pendingResult = GameResult(
      game: GameId.mines,
      difficulty: difficulty,
      outcome: won ? GameOutcome.won : GameOutcome.lost,
      elapsedMs: clock.elapsedMs,
    );
    // 끝난 판이 이어 하기로 살아나지 않게 바로 지운다.
    unawaited(scope.saves.delete(GameId.mines));
    _resultTimer = Timer(minesResultDelay, () => unawaited(_finish()));
  }

  Future<void> _finish() async {
    _resultTimer = null;
    final result = _pendingResult;
    // 이미 나가는 중이면(뒤로) 카드는 띄우지 않고, dispose가 기록만 넣는다.
    if (!mounted || result == null || !_routeActive) return;
    if (!_routeCurrent) {
      // 규칙 시트 등이 위에 있으면 닫힌 뒤에 카드를 띄운다.
      _resultTimer = Timer(minesResultDelay, () => unawaited(_finish()));
      return;
    }
    _pendingResult = null;
    final l = AppLocalizations.of(context);
    final choice = await finishGame(
      context,
      clock: clock,
      result: result,
      title: result.outcome == GameOutcome.won ? l.resultWon : l.resultLost,
      headline: formatClock(result.elapsedMs),
    );
    if (!mounted) return;
    if (choice.action == ResultAction.home) {
      Navigator.of(context).pop();
    } else {
      _newGame(choice.difficulty);
    }
  }

  // ---- 키보드 ----

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
      if (!isOver) unawaited(_scaffoldKey.currentState?.openPause());
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---- 화면 ----

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final game = _scope.gameOf(GameId.mines);
    return GameScaffold(
      key: _scaffoldKey,
      game: game,
      clock: clock,
      infoLeft: l.minesLeftInfo(engine.minesLeft),
      infoLeading: const GameIcon(
        LineIcon.flag,
        size: 18,
        color: GameColors.sub,
      ),
      difficulty: difficulty,
      hint: engine.flagMode ? l.minesHintFlag : l.minesHint,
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
    final toggleH = MinesModeToggle.heightFor(MediaQuery.textScalerOf(context));
    final side = max(
      0.0,
      min(
        constraints.maxWidth - 32,
        constraints.maxHeight - toggleH - _toggleGap - 8,
      ),
    );
    final canPlay = !isOver;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ImpactBox(
          impact: _impact,
          child: MinesBoard(
            touched: _touched,
            engine: engine,
            side: side,
            onTap: canPlay ? tapCell : null,
            onLongPress: canPlay ? longPressCell : null,
          ),
        ),
        const SizedBox(height: _toggleGap),
        MinesModeToggle(
          flagMode: engine.flagMode,
          onChanged: canPlay ? _setMode : null,
        ),
      ],
    );
  }
}
