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
import '../../widgets/impact.dart';
import '../../widgets/result_dialog.dart';
import '../../widgets/tool_button.dart';
import '../registry.dart';
import 'omok_ai.dart';
import 'omok_board.dart';
import 'omok_engine.dart';

/// 컴퓨터 수 고르기 함수 꼴(테스트에서 바꿔 끼운다).
typedef OmokMoveChooser = int Function(
  OmokEngine engine,
  Difficulty difficulty,
  Random random,
);

/// 오목 화면(Figma 15).
class OmokPage extends StatefulWidget {
  const OmokPage({
    super.key,
    required this.launch,
    this.random,
    this.chooseMove = chooseOmokMove,
  });

  final GameLaunch launch;

  /// 컴퓨터(쉬움)의 무작위(테스트에서 `Random(seed)` 주입). null이면 `Random()`.
  final Random? random;

  /// 컴퓨터 수 고르기.
  final OmokMoveChooser chooseMove;

  @override
  State<OmokPage> createState() => OmokPageState();
}

/// '생각 중'을 보여 주는 시간(이 뒤에 컴퓨터가 동기로 계산해 둔다).
const Duration omokThinkDelay = Duration(milliseconds: 350);

/// 판이 끝나고 결과 카드를 띄우기까지 판(이긴 줄)을 보여 주는 시간.
const Duration omokResultDelay = Duration(milliseconds: 600);

/// 판과 되돌리기 버튼 사이(Figma 15).
const double _toolGap = 38;

class OmokPageState extends State<OmokPage> {
  late OmokEngine engine;
  late GameClock clock;
  late Difficulty difficulty;
  bool isOver = false;

  /// 컴퓨터 차례(생각 중) 표시.
  bool thinking = false;

  /// 두 번 눌러 두기의 흐린 미리보기 칸.
  int? preview;

  /// 줄 간격이 24보다 작아 '두 번 눌러 두기'인지(판을 그릴 때 정함).
  bool confirmMode = false;

  late final Random _random = widget.random ?? Random();
  final GlobalKey<GameScaffoldState> _scaffoldKey = GlobalKey();

  final Impact _impact = Impact();
  Timer? _thinkTimer;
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
        _afterFrame(_save);
      case ResumeGame(:final save):
        final d = save.difficulty ?? Difficulty.normal;
        final restored = OmokEngine.fromJson(save.state);
        if (restored == null) {
          // 손상된 저장: 지우고 같은 난이도의 새 판으로.
          _start(d);
          _afterFrame(() async {
            await _scope.saves.delete(GameId.omok);
            await _save();
          });
        } else {
          difficulty = d;
          engine = restored;
          // 턴제라 멈춤 시트 없이 바로 이어 한다.
          clock = GameClock(initialMs: save.elapsedMs)..start();
          // 생각 중에 저장된 판이면 컴퓨터부터.
          if (engine.toPlay == Stone.white) {
            thinking = true;
            _afterFrame(() async {
              if (!isOver && clock.isRunning) _startThinking();
            });
          }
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
    engine = OmokEngine();
    clock = GameClock()..start();
    isOver = false;
    thinking = false;
    preview = null;
    _thinkTimer?.cancel();
    _thinkTimer = null;
    _resultTimer?.cancel();
    _resultTimer = null;
    _pendingResult = null;
  }

  void _newGame(Difficulty? d) {
    final old = clock;
    setState(() => _start(d ?? difficulty));
    old.dispose();
    unawaited(_save());
  }

  @override
  void dispose() {
    _thinkTimer?.cancel();
    _resultTimer?.cancel();
    // 결과 카드 전에 나갔으면 기록만 넣는다(저장은 이미 지웠다).
    final pending = _pendingResult;
    if (pending != null) {
      unawaited(_records?.submit(pending, perDifficulty: false));
    }
    clock.dispose();
    _impact.dispose();
    super.dispose();
  }

  AppScope get _scope => AppScope.of(context);

  bool get _routeActive => ModalRoute.of(context)?.isActive ?? true;

  bool get _routeCurrent => ModalRoute.of(context)?.isCurrent ?? true;

  Future<void> _save() async {
    if (isOver || engine.isOver || !mounted) return;
    await _scope.saves.save(
      SavedGame(
        game: GameId.omok,
        difficulty: difficulty,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.moves, engine.moveCount),
        state: engine.toJson(),
      ),
    );
  }

  // ---- 컴퓨터 ----

  void _startThinking() {
    _thinkTimer?.cancel();
    _thinkTimer = Timer(omokThinkDelay, _computerMove);
  }

  void _computerMove() {
    _thinkTimer = null;
    // 뒤로(leave)는 onPausedChanged를 부르지 않으므로 여기서 막는다.
    if (!mounted || isOver || !clock.isRunning) return;
    if (engine.toPlay != Stone.white) return;
    final i = widget.chooseMove(engine, difficulty, _random);
    if (!engine.play(i)) return;
    thinking = false;
    _impact.hit(0, 2);
    _scope.feedback.place(Sfx.stone);
    _changed();
  }

  void _onPausedChanged(bool paused) {
    if (paused) {
      _thinkTimer?.cancel();
      _thinkTimer = null;
    } else if (mounted &&
        !isOver &&
        engine.toPlay == Stone.white &&
        !engine.isOver) {
      setState(() => thinking = true);
      _startThinking();
    }
  }

  // ---- 입력 ----

  /// 칸 탭. [direct]면 미리보기 없이 바로 둔다(화면 읽기).
  void tapPoint(int i, {bool direct = false}) {
    if (isOver || thinking || engine.toPlay != Stone.black) return;
    if (engine.at(i) != Stone.none) return;
    if (confirmMode && !direct && preview != i) {
      setState(() => preview = i);
      return;
    }
    if (!engine.play(i)) return;
    preview = null;
    _impact.hit(0, 2);
    _scope.feedback.place(Sfx.stone);
    if (engine.isOver) {
      _changed();
      return;
    }
    thinking = true;
    _startThinking();
    _changed();
  }

  void _undo() {
    if (isOver || thinking || !engine.undoPair()) return;
    _scope.feedback.tap(Sfx.back);
    preview = null;
    setState(() {});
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

  /// 판이 끝남: 입력·자동 저장을 막고, 이긴 줄을 보여 준 뒤 결과 카드.
  void _end() {
    clock.pause();
    _thinkTimer?.cancel();
    _thinkTimer = null;
    final scope = _scope;
    final outcome = switch (engine.status) {
      OmokStatus.blackWon => GameOutcome.won,
      OmokStatus.whiteWon => GameOutcome.lost,
      _ => GameOutcome.draw,
    };
    switch (outcome) {
      case GameOutcome.won:
        scope.feedback.success();
      case GameOutcome.lost:
        scope.feedback.error();
      case GameOutcome.draw:
      case GameOutcome.ended:
        scope.feedback.tap();
    }
    setState(() {
      isOver = true;
      thinking = false;
      preview = null;
    });
    _records = scope.records;
    _pendingResult = GameResult(
      game: GameId.omok,
      difficulty: difficulty,
      outcome: outcome,
      elapsedMs: clock.elapsedMs,
    );
    // 끝난 판이 이어 하기로 살아나지 않게 바로 지운다.
    unawaited(scope.saves.delete(GameId.omok));
    _resultTimer = Timer(omokResultDelay, () => unawaited(_finish()));
  }

  Future<void> _finish() async {
    _resultTimer = null;
    final result = _pendingResult;
    // 이미 나가는 중이면(뒤로) 카드는 띄우지 않고, dispose가 기록만 넣는다.
    if (!mounted || result == null || !_routeActive) return;
    if (!_routeCurrent) {
      // 규칙 시트 등이 위에 있으면 닫힌 뒤에 카드를 띄운다.
      _resultTimer = Timer(omokResultDelay, () => unawaited(_finish()));
      return;
    }
    _pendingResult = null;
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    final choice = await finishGame(
      context,
      clock: clock,
      result: result,
      title: switch (result.outcome) {
        GameOutcome.won => l.resultWon,
        GameOutcome.lost => l.resultLost,
        GameOutcome.draw || GameOutcome.ended => l.resultDraw,
      },
      headline: formatClock(result.elapsedMs),
      detail: (u) => l.recordWinsLosses(
        formatNumber(u.after.wins, locale),
        formatNumber(u.after.losses, locale),
      ),
      showNewBest: false,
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
    final keys = HardwareKeyboard.instance;
    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.keyU ||
        (key == LogicalKeyboardKey.keyZ &&
            (keys.isControlPressed || keys.isMetaPressed))) {
      _undo();
      return KeyEventResult.handled;
    }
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
    final game = _scope.gameOf(GameId.omok);
    final canUndo = engine.canUndoPair && !thinking && !isOver;
    final turn = isOver
        ? OmokTurn.none
        : (thinking || engine.toPlay == Stone.white
              ? OmokTurn.thinking
              : OmokTurn.mine);
    return GameScaffold(
      key: _scaffoldKey,
      game: game,
      clock: clock,
      infoLeft: '',
      infoBar: OmokInfoBar(level: difficultyLabel(l, difficulty), turn: turn),
      difficulty: difficulty,
      hint: confirmMode ? l.omokHintConfirm : l.omokHint,
      isOver: isOver,
      onSave: _save,
      onNewGame: _newGame,
      onPausedChanged: _onPausedChanged,
      board: Flexible(
        child: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: LayoutBuilder(builder: _layout),
        ),
      ),
      tools: Padding(
        padding: const EdgeInsets.only(top: _toolGap),
        child: Center(
          child: ToolButton(
            key: const ValueKey('omok-undo'),
            icon: Icon(
              Icons.undo,
              size: 24,
              color: canUndo ? GameColors.ink : GameColors.border,
            ),
            label: l.toolUndo,
            onPressed: canUndo ? _undo : null,
          ),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final side = omokBoardSide(constraints.maxWidth, constraints.maxHeight);
    final confirm = side > 0 && omokPitch(side) < omokMinPitch;
    if (confirm != confirmMode) {
      // 안내 글이 판 크기에 따라 바뀌므로 그린 뒤에 고친다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || confirmMode == confirm) return;
        setState(() {
          confirmMode = confirm;
          if (!confirm) preview = null;
        });
      });
    }
    final canTap = !isOver && !thinking && engine.toPlay == Stone.black;
    // 판 높이만 차지해서 되돌리기가 판 바로 아래(38)에 오게 한다.
    return SizedBox(
      width: constraints.maxWidth,
      height: side,
      child: Center(
        child: ImpactBox(
          impact: _impact,
          child: OmokBoard(
            engine: engine,
            side: side,
            preview: preview,
            onTapPoint: canTap ? tapPoint : null,
          ),
        ),
      ),
    );
  }
}
