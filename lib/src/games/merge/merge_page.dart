import 'dart:async';
import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/format.dart';
import '../../core/game_clock.dart';
import '../../core/game_id.dart';
import '../../core/records.dart';
import '../../core/save_store.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/impact.dart';
import '../../widgets/result_dialog.dart';
import '../../widgets/tool_button.dart';
import '../registry.dart';
import 'merge_board.dart';
import 'merge_engine.dart';

/// 숫자 합치기 화면(Figma 13).
class MergePage extends StatefulWidget {
  const MergePage({super.key, required this.launch, this.random});

  final GameLaunch launch;

  /// 새 타일 자리·값용 무작위(테스트에서 `Random(seed)` 주입). null이면 `Random()`.
  final Random? random;

  @override
  State<MergePage> createState() => MergePageState();
}

/// 한 수의 애니메이션 시간.
const Duration mergeAnimationDuration = Duration(milliseconds: 220);

/// 끝난 판·목표 도달 카드를 띄우기 전 기다리는 시간(애니메이션이 보이게).
const Duration mergeCardDelay = Duration(milliseconds: 300);

/// 이만큼 끌면 한 수(px).
const double mergeSwipeDistance = 24;

/// 짧게 끌었어도 이보다 빠르면 한 수(px/s).
const double mergeFlingSpeed = 300;

class MergePageState extends State<MergePage>
    with SingleTickerProviderStateMixin {
  late MergeEngine engine;
  late GameClock clock;
  bool isOver = false;

  late final Random _random = widget.random ?? Random();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: mergeAnimationDuration,
  );
  final GlobalKey<GameScaffoldState> _scaffoldKey = GlobalKey();

  final Impact _impact = Impact();
  MergeAnimation? _animation;
  bool _dialogOpen = false;
  Timer? _cardTimer;

  /// 결과 카드 전에 페이지가 닫히면 기록만 넣기 위해 들고 있는 결과.
  GameResult? _pendingResult;
  RecordsStore? _records;

  @override
  void initState() {
    super.initState();
    switch (widget.launch) {
      case NewGame():
        _start();
        _afterFrame(_save);
      case ResumeGame(:final save):
        final restored = MergeEngine.fromJson(save.state, random: _random);
        if (restored == null) {
          // 손상된 저장: 지우고 새 판으로.
          _start();
          _afterFrame(() async {
            await _scope.saves.delete(GameId.merge);
            await _save();
          });
        } else {
          engine = restored;
          // 턴제라 멈춤 시트 없이 바로 이어 한다.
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
  void _start() {
    engine = MergeEngine(random: _random);
    clock = GameClock()..start();
    isOver = false;
    _dialogOpen = false;
    _animation = null;
    _cardTimer?.cancel();
    _cardTimer = null;
    _pendingResult = null;
    _controller.stop();
  }

  void _newGame([Object? _]) {
    final old = clock;
    setState(_start);
    old.dispose();
    unawaited(_save());
  }

  @override
  void dispose() {
    _cardTimer?.cancel();
    final pending = _pendingResult;
    if (pending != null) {
      unawaited(_records?.submit(pending, perDifficulty: false));
    }
    _controller.dispose();
    _impact.dispose();
    clock.dispose();
    super.dispose();
  }

  AppScope get _scope => AppScope.of(context);

  bool get _routeActive => ModalRoute.of(context)?.isActive ?? true;

  bool get _routeCurrent => ModalRoute.of(context)?.isCurrent ?? true;

  bool get _canPlay => !isOver && !_dialogOpen;

  /// 앱이 앞에 보이는지(생명주기를 아직 모르면 보인다고 본다).
  bool get _appVisible {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  Future<void> _save() async {
    if (isOver || engine.isOver || !mounted) return;
    await _scope.saves.save(
      SavedGame(
        game: GameId.merge,
        difficulty: null,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.score, engine.score),
        state: engine.toJson(),
      ),
    );
  }

  // ---- 수 ----

  /// 한 수 두기(스와이프·키·화면 읽기 동작).
  void slide(MergeDirection d) {
    if (!_canPlay) return;
    final old = <int, int>{};
    for (var i = 0; i < MergeEngine.cells; i++) {
      final t = engine.tileAt(i);
      if (t != null) old[t.id] = t.value;
    }
    final move = engine.move(d);
    if (move == null) return;
    final feedback = _scope.feedback;
    if (move.isOver) {
      feedback.error();
    } else if (move.reachedTarget) {
      feedback.success();
    } else if (move.merged.isNotEmpty) {
      feedback.place();
    }
    final animate = !MediaQuery.disableAnimationsOf(context);
    if (move.merged.isNotEmpty) {
      // 합쳐질 때 민 쪽으로 판이 살짝 밀린다. 많이 합칠수록 조금 더.
      final k = 2.0 + min(3, move.merged.length);
      switch (d) {
        case MergeDirection.left:
          _impact.hit(-k, 0);
        case MergeDirection.right:
          _impact.hit(k, 0);
        case MergeDirection.up:
          _impact.hit(0, -k);
        case MergeDirection.down:
          _impact.hit(0, k);
      }
    }
    setState(() {
      _animation = animate ? MergeAnimation(move: move, oldValues: old) : null;
    });
    if (animate) {
      unawaited(_controller.forward(from: 0));
    } else {
      _controller.value = 1;
    }
    if (move.isOver) {
      _end();
      _cardTimer = Timer(mergeCardDelay, () => unawaited(_finish()));
      return;
    }
    unawaited(_save());
    if (move.reachedTarget) {
      _dialogOpen = true;
      _cardTimer = Timer(mergeCardDelay, () => unawaited(_showTarget()));
    }
  }

  void _undo() {
    if (!_canPlay || !engine.undo()) return;
    _scope.feedback.tap();
    _controller.stop();
    setState(() => _animation = null);
    unawaited(_save());
  }

  /// 판이 끝남: 입력·자동 저장을 막고 저장을 지운다(결과는 곧 카드로).
  void _end() {
    clock.pause();
    final scope = _scope;
    setState(() => isOver = true);
    _records = scope.records;
    _pendingResult = GameResult(
      game: GameId.merge,
      outcome: GameOutcome.ended,
      elapsedMs: clock.elapsedMs,
      score: engine.score,
      maxTile: engine.maxTile,
    );
    unawaited(scope.saves.delete(GameId.merge));
  }

  /// 목표 숫자 카드: 계속하기(시스템 뒤로 포함) 또는 여기서 끝내기.
  Future<void> _showTarget() async {
    _cardTimer = null;
    if (!mounted || isOver || !_routeActive) return;
    // 시트가 위에 있거나 앱이 가려져 있으면 기다린다. 가려진 채 카드를 띄우면
    // 돌아올 때 공통 틀이 멈춤 시트를 카드 위에 겹쳐 띄우고, 거기서 '처음으로'를
    // 누르면 페이지 대신 카드가 닫혀 화면에 갇힌다(M3 검정에서 찾음).
    if (!_routeCurrent || !_appVisible) {
      _cardTimer = Timer(mergeCardDelay, () => unawaited(_showTarget()));
      return;
    }
    final l = AppLocalizations.of(context);
    final wasRunning = clock.isRunning;
    clock.pause();
    final action = await showResultDialog(
      context,
      title: l.mergeTargetTitle,
      subtitle: l.mergeScore,
      headline: formatNumber(engine.score, l.localeName),
      isNewBest: false,
      detail: l.mergeTargetDetail,
      newGameLabel: l.resume,
      homeLabel: l.mergeEndHere,
      backAction: ResultAction.newGame,
    );
    if (!mounted) return;
    _dialogOpen = false;
    if (action == ResultAction.home) {
      _end();
      await _finish();
      return;
    }
    if (wasRunning) clock.start();
    setState(() {});
  }

  Future<void> _finish() async {
    _cardTimer = null;
    final result = _pendingResult;
    // 이미 나가는 중이면(뒤로) 카드는 띄우지 않고, dispose가 기록만 넣는다.
    if (!mounted || result == null || !_routeActive) return;
    if (!_routeCurrent) {
      // 규칙·멈춤 시트가 위에 있으면 닫힌 뒤에 카드를 띄운다.
      _cardTimer = Timer(mergeCardDelay, () => unawaited(_finish()));
      return;
    }
    _pendingResult = null;
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    final choice = await finishGame(
      context,
      clock: clock,
      result: result,
      title: l.resultGameOver,
      subtitle: l.mergeScore,
      headline: formatNumber(result.score ?? 0, locale),
      detail: (u) {
        final best = u.after.bestScore;
        final tile = u.after.bestTile;
        return l.mergeResultDetail(
          best == null ? l.noRecord : formatNumber(best, locale),
          tile == null ? l.noRecord : formatNumber(tile, locale),
        );
      },
      newGameLabel: l.playAgain,
    );
    if (!mounted) return;
    if (choice.action == ResultAction.home) {
      Navigator.of(context).pop();
    } else {
      _newGame();
    }
  }

  // ---- 스와이프 ----

  Offset _drag = Offset.zero;
  bool _dragUsed = false;

  void _panStart(DragStartDetails d) {
    _drag = Offset.zero;
    _dragUsed = false;
  }

  static MergeDirection? _directionOf(Offset v) {
    if (v.dx.abs() == v.dy.abs()) return null;
    if (v.dx.abs() > v.dy.abs()) {
      return v.dx > 0 ? MergeDirection.right : MergeDirection.left;
    }
    return v.dy > 0 ? MergeDirection.down : MergeDirection.up;
  }

  void _panUpdate(DragUpdateDetails d) {
    if (_dragUsed) return;
    _drag += d.delta;
    if (max(_drag.dx.abs(), _drag.dy.abs()) < mergeSwipeDistance) return;
    final dir = _directionOf(_drag);
    if (dir == null) return;
    _dragUsed = true;
    slide(dir);
  }

  void _panEnd(DragEndDetails d) {
    if (_dragUsed) return;
    _dragUsed = true;
    final v = d.velocity.pixelsPerSecond;
    if (max(v.dx.abs(), v.dy.abs()) < mergeFlingSpeed) return;
    final dir = _directionOf(v);
    if (dir != null) slide(dir);
  }

  // ---- 키보드 ----

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final dir = switch (key) {
      LogicalKeyboardKey.arrowLeft => MergeDirection.left,
      LogicalKeyboardKey.arrowRight => MergeDirection.right,
      LogicalKeyboardKey.arrowUp => MergeDirection.up,
      LogicalKeyboardKey.arrowDown => MergeDirection.down,
      _ => null,
    };
    if (dir != null) {
      slide(dir);
      return KeyEventResult.handled;
    }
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
    final game = _scope.gameOf(GameId.merge);
    final canUndo = _canPlay && engine.canUndo;
    return GameScaffold(
      key: _scaffoldKey,
      game: game,
      clock: clock,
      infoLeft: '',
      showInfo: false,
      hint: l.mergeHint,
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
      tools: Padding(
        padding: const EdgeInsets.only(top: 32),
        child: Center(
          child: ToolButton(
            key: const ValueKey('merge-undo'),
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

  String _rowsValue(AppLocalizations l) => [
    for (var r = 0; r < MergeEngine.size; r++)
      l.mergeRowValue(
        r + 1,
        [
          for (var c = 0; c < MergeEngine.size; c++)
            switch (engine.valueAt(r * MergeEngine.size + c)) {
              0 => l.mergeEmpty,
              final v => formatNumber(v, l.localeName),
            },
        ].join(', '),
      ),
  ].join('\n');

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    final cardH = mergeCardHeight(MediaQuery.textScalerOf(context));
    final h = constraints.maxHeight;
    final side = max(0.0, min(constraints.maxWidth - 32, h - cardH - 12));
    final gap = (h - cardH - side).clamp(12.0, 28.0);
    final best = max(
      _scope.records.of(GameId.merge).bucket(null).bestScore ?? 0,
      engine.score,
    );
    final canPlay = _canPlay;
    return QuickDrag(
      child: GestureDetector(
        key: const ValueKey('merge-swipe'),
        behavior: HitTestBehavior.opaque,
        // 손가락을 댄 곳부터 잰다(끌기로 알아챈 뒤부터 재면 그만큼 늦다).
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: canPlay ? _panStart : null,
        onPanUpdate: canPlay ? _panUpdate : null,
        onPanEnd: canPlay ? _panEnd : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MergeScoreCards(
                height: cardH,
                cards: [
                  (l.mergeScore, formatNumber(engine.score, locale)),
                  (l.mergeBest, formatNumber(best, locale)),
                ],
              ),
            ),
            SizedBox(height: gap),
            Semantics(
              container: true,
              label: l.mergeBoard,
              value: _rowsValue(l),
              customSemanticsActions: canPlay
                  ? {
                      CustomSemanticsAction(label: l.mergeSlideLeft): () =>
                          slide(MergeDirection.left),
                      CustomSemanticsAction(label: l.mergeSlideRight): () =>
                          slide(MergeDirection.right),
                      CustomSemanticsAction(label: l.mergeSlideUp): () =>
                          slide(MergeDirection.up),
                      CustomSemanticsAction(label: l.mergeSlideDown): () =>
                          slide(MergeDirection.down),
                    }
                  : null,
              child: ImpactBox(
                impact: _impact,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => MergeBoard(
                    engine: engine,
                    side: side,
                    animation: _animation,
                    t: _controller.value,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
