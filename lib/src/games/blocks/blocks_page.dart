import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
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
import '../registry.dart';
import 'blocks_board.dart';
import 'blocks_engine.dart';
import 'blocks_input.dart';
import 'blocks_motion.dart';

/// 블록 내리기 화면(Figma 11, 끝 16).
class BlocksPage extends StatefulWidget {
  const BlocksPage({super.key, required this.launch, this.random});

  final GameLaunch launch;

  /// 조각 순서용 무작위(테스트에서 `Random(seed)` 주입). null이면 `Random()`.
  final Random? random;

  @override
  State<BlocksPage> createState() => BlocksPageState();
}

/// 판 끌기에서 방향을 정하는 거리(px).
const double _axisLockPx = 12;

/// 이보다 빠르게 아래로 밀면 떨어뜨리기(px/s).
const double _flingDownSpeed = 1000;

/// 판과 옆 칸 사이.
const double _sideGap = 16;

class BlocksPageState extends State<BlocksPage>
    with SingleTickerProviderStateMixin {
  late BlocksEngine engine;
  late GameClock clock;
  bool isOver = false;

  late final Random _random = widget.random ?? Random();
  late final Ticker _ticker;
  final BoardRepaint _boardRepaint = BoardRepaint();
  final BlocksMotion _motion = BlocksMotion();
  final Impact _impact = Impact();
  final AutoRepeat _repeat = AutoRepeat();
  final GlobalKey<GameScaffoldState> _scaffoldKey = GlobalKey();

  int _lastMs = 0;
  int _seenRevision = 0;
  int _seenStats = 0;
  int _seenLocks = 0;
  bool _finishing = false;

  /// 페이지 build 횟수(테스트에서 매 프레임 build가 없는지 확인).
  @visibleForTesting
  int buildCount = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    switch (widget.launch) {
      case NewGame():
        _start();
        _ticker.start();
        _afterFrame(_save);
      case ResumeGame(:final save):
        final restored = BlocksEngine.fromJson(save.state, random: _random);
        if (restored == null) {
          // 손상된 저장: 지우고 새 판으로.
          _start();
          _ticker.start();
          _afterFrame(() async {
            await _scope.saves.delete(GameId.blocks);
            await _save();
          });
        } else {
          _useEngine(restored);
          clock = GameClock(initialMs: save.elapsedMs)..start();
          // 이어 하면 바로 떨어지지 않게 멈춤 시트(04)부터.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            unawaited(_scaffoldKey.currentState?.openPause());
          });
        }
    }
  }

  void _afterFrame(Future<void> Function() action) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(action());
    });
  }

  void _useEngine(BlocksEngine e) {
    engine = e;
    _seenRevision = e.revision;
    _seenStats = e.statsRevision;
    _seenLocks = e.lockCount;
    _motion.reset(e);
  }

  /// 새 판(시계도 새로). 옛 시계는 부른 쪽이 정리한다.
  void _start() {
    _useEngine(BlocksEngine(random: _random));
    clock = GameClock()..start();
    isOver = false;
    _finishing = false;
    _repeat.clear();
  }

  void _newGame([Object? _]) {
    final old = clock;
    setState(_start);
    old.dispose();
    if (!_ticker.isActive) {
      _lastMs = 0;
      _ticker.start();
    }
    unawaited(_save());
  }

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    _boardRepaint.dispose();
    _impact.dispose();
    super.dispose();
  }

  AppScope get _scope => AppScope.of(context);

  bool get _canPlay => !isOver && clock.isRunning;

  Future<void> _save() async {
    if (isOver || engine.isOver || !mounted) return;
    await _scope.saves.save(
      SavedGame(
        game: GameId.blocks,
        difficulty: null,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.score, engine.score),
        state: engine.toJson(),
      ),
    );
  }

  // ---- 게임 고리 ----

  void _onTick(Duration elapsed) {
    final now = elapsed.inMilliseconds;
    final dt = now - _lastMs;
    _lastMs = now;
    if (!_canPlay) return;
    final reps = _repeat.advance(dt);
    final held = _repeat.current;
    if (held is BlocksAction) {
      for (var i = 0; i < reps && !engine.isOver; i++) {
        _apply(held);
      }
    }
    engine.tick(dt);
    _process();
    if (_motion.advance(dt / 1000)) _boardRepaint.notify();
  }

  void _onPaused(bool paused) {
    if (paused) {
      _ticker.stop();
      _repeat.clear();
      return;
    }
    if (isOver || !clock.isRunning || _ticker.isActive) return;
    _lastMs = 0;
    _ticker.start();
  }

  /// 엔진이 바뀐 뒤: 다시 그리기·저장·피드백·끝.
  void _process() {
    if (!mounted) return;
    if (engine.revision != _seenRevision) {
      _seenRevision = engine.revision;
      _move();
      _boardRepaint.notify();
    }
    final statsChanged = engine.statsRevision != _seenStats;
    _seenStats = engine.statsRevision;
    if (engine.lockCount != _seenLocks) {
      _seenLocks = engine.lockCount;
      if (!engine.isOver) {
        final feedback = _scope.feedback;
        if (engine.lastCleared > 0) {
          feedback.success();
        } else {
          feedback.place();
        }
        unawaited(_save());
      }
    }
    if (engine.isOver && !_finishing) {
      _finishing = true;
      _ticker.stop();
      _repeat.clear();
      _motion.reset(engine);
      _boardRepaint.notify();
      // 끝난 판은 이제부터 저장하지 않는다(뒤로·생명주기 포함).
      setState(() => isOver = true);
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_finish());
      });
      return;
    }
    if (statsChanged) setState(() {});
  }

  /// 바뀐 자리로 그림이 미끄러지게 하고, 떨어뜨리면 판도 함께 눌린다.
  void _move() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.reset(engine);
      return;
    }
    final locked = engine.lockCount != _seenLocks;
    final dropped = _motion.follow(engine);
    if (!locked) return;
    final rows = engine.lastCleared;
    _impact.hit(0, min(9.0, 1 + dropped * 0.35 + rows * 1.5));
  }

  Future<void> _finish() async {
    clock.pause();
    _scope.feedback.error();
    final l = AppLocalizations.of(context);
    final score = engine.score;
    final lines = engine.lines;
    final choice = await finishGame(
      context,
      clock: clock,
      result: GameResult(
        game: GameId.blocks,
        outcome: GameOutcome.ended,
        elapsedMs: clock.elapsedMs,
        score: score,
      ),
      title: l.resultGameOver,
      subtitle: l.blocksScore,
      headline: formatNumber(score, l.localeName),
      detail: (u) {
        final best = u.after.bestScore;
        return l.blocksResultDetail(
          best == null ? l.noRecord : formatNumber(best, l.localeName),
          formatNumber(lines, l.localeName),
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

  // ---- 입력 ----

  void _apply(BlocksAction a) {
    switch (a) {
      case BlocksAction.left:
        engine.moveLeft();
      case BlocksAction.right:
        engine.moveRight();
      case BlocksAction.rotate:
        engine.rotate();
      case BlocksAction.softDrop:
        engine.softDrop();
      case BlocksAction.hardDrop:
        engine.hardDrop();
    }
  }

  /// 한 번 실행.
  void act(BlocksAction a) {
    if (!_canPlay) return;
    _apply(a);
    _process();
  }

  void _press(BlocksAction a) {
    if (!_canPlay) return;
    act(a);
    if (repeats(a) && !isOver) _repeat.press(a);
  }

  void _releaseButton(BlocksAction a) => _repeat.release(a);

  // 판 제스처: 탭 = 돌리기, 가로 끌기 = 칸 이동, 아래로 빠르게 = 떨어뜨리기.
  Offset _dragTotal = Offset.zero;
  Axis? _dragAxis;
  double _dragAcc = 0;
  double _cell = figmaCell;

  void _panStart(DragStartDetails d) {
    _dragTotal = Offset.zero;
    _dragAxis = null;
    _dragAcc = 0;
  }

  void _panUpdate(DragUpdateDetails d) {
    _dragTotal += d.delta;
    if (_dragAxis == null) {
      if (_dragTotal.distance < _axisLockPx) return;
      _dragAxis = _dragTotal.dx.abs() > _dragTotal.dy.abs()
          ? Axis.horizontal
          : Axis.vertical;
      // 첫 칸은 반 칸만 밀어도 움직인다(반응이 늦게 느껴지지 않게).
      if (_dragAxis == Axis.horizontal) {
        _dragAcc = _dragTotal.dx + _dragTotal.dx.sign * _cell * 0.45;
      }
    } else if (_dragAxis == Axis.horizontal) {
      _dragAcc += d.delta.dx;
    }
    if (_dragAxis != Axis.horizontal || !_canPlay) return;
    var moved = false;
    while (_dragAcc >= _cell) {
      _dragAcc -= _cell;
      engine.moveRight();
      moved = true;
    }
    while (_dragAcc <= -_cell) {
      _dragAcc += _cell;
      engine.moveLeft();
      moved = true;
    }
    if (moved) _process();
  }

  void _panEnd(DragEndDetails d) {
    if (_dragAxis == Axis.vertical &&
        d.velocity.pixelsPerSecond.dy > _flingDownSpeed) {
      act(BlocksAction.hardDrop);
    }
    _dragAxis = null;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final repeat = event is KeyRepeatEvent;
    BlocksAction? action;
    if (key == LogicalKeyboardKey.arrowLeft) {
      action = BlocksAction.left;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      action = BlocksAction.right;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      action = BlocksAction.softDrop;
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyX) {
      if (!repeat) action = BlocksAction.rotate;
    } else if (key == LogicalKeyboardKey.space) {
      if (!repeat) action = BlocksAction.hardDrop;
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.keyP) {
      if (!repeat && !isOver) {
        unawaited(_scaffoldKey.currentState?.openPause());
      }
      return KeyEventResult.handled;
    } else {
      return KeyEventResult.ignored;
    }
    if (action != null) act(action);
    return KeyEventResult.handled;
  }

  // ---- 화면 ----

  @override
  Widget build(BuildContext context) {
    buildCount++;
    final l = AppLocalizations.of(context);
    final game = _scope.gameOf(GameId.blocks);
    // 키는 포커스된 위젯에서 위(조상)로 올라간다. 화면 전체를 이 Focus로
    // 감싸서 위 막대 버튼(뒤로·규칙·멈춤)에 포커스가 있어도 화살표·Space가
    // 버튼을 누르지 않고 게임 동작이 되게 한다. Enter는 처리하지 않으므로
    // 포커스된 버튼은 Enter로 누를 수 있다. 시트는 다른 화면(route)이라
    // 이 Focus 밖이다.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: GameScaffold(
        key: _scaffoldKey,
        game: game,
        clock: clock,
        infoLeft: '',
        showInfo: false,
        hint: l.blocksHint,
        isOver: isOver,
        pauseOnInactive: true,
        rulesWhenOver: false,
        onPausedChanged: _onPaused,
        onSave: _save,
        onNewGame: _newGame,
        board: Flexible(
          child: Focus(autofocus: true, child: LayoutBuilder(builder: _layout)),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final l = AppLocalizations.of(context);
    final w = constraints.maxWidth;
    final h = constraints.maxHeight;
    final scaler = MediaQuery.textScalerOf(context);
    final diameter = min(60.0, (w - 64) / 5);
    final controlsH = diameter + 8 + scaler.scale(14);
    final fit = min(
      (w - 32 - _sideGap - BlocksSidePanel.width) / BlocksEngine.cols,
      (h - controlsH - 16) / BlocksEngine.rows,
    );
    final cell = max(8, fit.floorToDouble()).toDouble();
    _cell = cell;
    final boardW = cell * BlocksEngine.cols;
    final boardH = cell * BlocksEngine.rows;
    final gap = (h - boardH - controlsH).clamp(16.0, 48.0);
    // 남는 높이는 버튼과 안내 사이로 보낸다(Figma처럼 안내는 아래쪽).
    // 안내 아래에도 24쯤 남기려고 남는 높이에서 최대 24를 뺀다.
    final spare = h - boardH - gap - controlsH;
    final height = h.isFinite ? h - spare.clamp(0.0, 24.0) : null;
    final locale = l.localeName;
    final canPlay = !isOver;
    return SizedBox(
      height: height,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: boardH,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    label: l.blocksBoard,
                    container: true,
                    child: QuickDrag(
                      child: ImpactBox(
                        impact: _impact,
                        child: GestureDetector(
                          key: const ValueKey('blocks-board'),
                          behavior: HitTestBehavior.opaque,
                          dragStartBehavior: DragStartBehavior.down,
                          onTap: canPlay
                              ? () => act(BlocksAction.rotate)
                              : null,
                          onPanStart: canPlay ? _panStart : null,
                          onPanUpdate: canPlay ? _panUpdate : null,
                          onPanEnd: canPlay ? _panEnd : null,
                          child: RepaintBoundary(
                            child: Container(
                              width: boardW,
                              height: boardH,
                              decoration: BoxDecoration(
                                color: GameColors.surface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: CustomPaint(
                                painter: BlocksBoardPainter(
                                  engine: engine,
                                  cell: cell,
                                  motion: _motion,
                                  repaint: _boardRepaint,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: _sideGap),
                  RepaintBoundary(
                    child: BlocksSidePanel(
                      next: engine.next,
                      scale: min(1, cell / figmaCell),
                      nextLabel: l.blocksNext,
                      stats: [
                        (l.blocksScore, formatNumber(engine.score, locale)),
                        (l.blocksLines, formatNumber(engine.lines, locale)),
                        (l.blocksLevel, formatNumber(engine.level, locale)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: gap),
          RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: BlocksControls(
                diameter: diameter,
                enabled: canPlay,
                labels: [
                  l.blocksLeft,
                  l.blocksRotate,
                  l.blocksRight,
                  l.blocksSoftDrop,
                  l.blocksHardDrop,
                ],
                onDown: _press,
                onUp: _releaseButton,
                onTap: act,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
