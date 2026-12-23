import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/format.dart';
import '../../core/game_clock.dart';
import '../../core/game_id.dart';
import '../../core/records.dart';
import '../../core/save_store.dart';
import '../../core/sound.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/impact.dart';
import '../../widgets/result_dialog.dart';
import '../registry.dart';
import 'shooter_board.dart';
import 'shooter_engine.dart';

/// 비행기 슈팅 화면(Figma 41·42, 끝 43).
class ShooterPage extends StatefulWidget {
  const ShooterPage({super.key, required this.launch, this.random});

  final GameLaunch launch;

  /// 적이 나오는 순서용 무작위(테스트에서 `Random(seed)` 주입).
  final Random? random;

  @override
  State<ShooterPage> createState() => ShooterPageState();
}

/// 키보드로 움직이는 빠르기(판 좌표/초).
const double _keySpeed = 280;

/// 손가락보다 조금 더 움직여 짧게 밀어도 된다.
const double _dragGain = 1.2;

class ShooterPageState extends State<ShooterPage>
    with SingleTickerProviderStateMixin {
  late ShooterEngine engine;
  late GameClock clock;
  bool isOver = false;

  late final Random _random = widget.random ?? Random();
  late final Ticker _ticker;
  final SkyRepaint _sky = SkyRepaint();
  final GlobalKey<GameScaffoldState> _scaffoldKey = GlobalKey();

  final Impact _impact = Impact();
  Duration _last = Duration.zero;
  int _seenStats = 0;
  bool _finishing = false;

  /// 지금 닿아 있는 손가락(닿은 순서). 맨 앞이 운전한다.
  final List<int> _fingers = [];

  /// 폭탄 버튼을 누른 손가락.
  int? _bombFinger;
  final Set<LogicalKeyboardKey> _keys = {};

  /// 판 좌표 1이 화면에서 몇 px인지.
  double _scale = 1;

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
        final restored = ShooterEngine.fromJson(save.state, random: _random);
        if (restored == null) {
          // 손상된 저장: 지우고 새 판으로.
          _start();
          _ticker.start();
          _afterFrame(() async {
            await _scope.saves.delete(GameId.shooter);
            await _save();
          });
        } else {
          _useEngine(restored);
          clock = GameClock(initialMs: save.elapsedMs)..start();
          // 이어 하면 바로 움직이지 않게 멈춤 시트(04)부터.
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

  void _useEngine(ShooterEngine e) {
    engine = e;
    _seenStats = e.statsRevision;
  }

  /// 새 판(시계도 새로). 옛 시계는 부른 쪽이 정리한다.
  void _start() {
    _useEngine(ShooterEngine(random: _random));
    clock = GameClock()..start();
    isOver = false;
    _finishing = false;
    _sky.calm();
    _releaseAll();
  }

  void _newGame([Object? _]) {
    final old = clock;
    setState(_start);
    old.dispose();
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    unawaited(_save());
  }

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    _sky.dispose();
    _impact.dispose();
    super.dispose();
  }

  AppScope get _scope => AppScope.of(context);

  bool get _canPlay => !isOver && clock.isRunning;

  Future<void> _save() async {
    if (isOver || engine.isOver || !mounted) return;
    await _scope.saves.save(
      SavedGame(
        game: GameId.shooter,
        difficulty: null,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.score, engine.score),
        state: engine.toJson(),
      ),
    );
  }

  // ---- 게임 고리 ----

  void _onTick(Duration elapsed) {
    final us = min(
      (elapsed - _last).inMicroseconds,
      maxShooterTickMs * Duration.microsecondsPerMillisecond,
    );
    _last = elapsed;
    if (!_canPlay) return;
    final dt = us / Duration.microsecondsPerSecond;
    _steerByKeys(dt);
    engine.tickMicros(us);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _sky.advance(dt, engine.x);
    }
    _process();
    _sky.notify();
  }

  void _onPaused(bool paused) {
    if (paused) {
      _ticker.stop();
      _releaseAll();
      return;
    }
    if (isOver || !clock.isRunning || _ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  /// 엔진이 바뀐 뒤: 진동·저장·끝·위아래 글자.
  void _process() {
    final feedback = _scope.feedback;
    for (final event in engine.takeEvents()) {
      switch (event) {
        case ShooterEvent.item:
          feedback.tap(Sfx.power);
        case ShooterEvent.bomb:
          feedback.place(Sfx.bomb);
          // '동작 줄이기'면 고리의 시간이 흐르지 않아 남으므로 아예 그리지 않는다.
          if (!MediaQuery.disableAnimationsOf(context)) {
            _sky.ring(engine.x, engine.y);
          }
          _impact.hit(0, -4);
        case ShooterEvent.hit:
          feedback.sound(Sfx.foe);
          _impact.hit(0, -1.5);
        case ShooterEvent.hurt:
          feedback.error(Sfx.hurt);
          _impact.hit(3, 7);
        case ShooterEvent.bossIn:
          unawaited(_save());
        case ShooterEvent.stageUp:
          feedback.success();
          _impact.hit(0, -7);
          unawaited(_save());
        case ShooterEvent.over:
          break;
      }
    }
    if (engine.isOver && !_finishing) {
      _finishing = true;
      _ticker.stop();
      _releaseAll();
      // 끝난 판은 이제부터 저장하지 않는다(뒤로·생명주기 포함).
      setState(() => isOver = true);
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_finish());
      });
      return;
    }
    if (engine.statsRevision != _seenStats) {
      _seenStats = engine.statsRevision;
      setState(() {});
    }
  }

  Future<void> _finish() async {
    clock.pause();
    _scope.feedback.error();
    final l = AppLocalizations.of(context);
    final score = engine.score;
    final stage = engine.stage;
    final choice = await finishGame(
      context,
      clock: clock,
      result: GameResult(
        game: GameId.shooter,
        outcome: GameOutcome.ended,
        elapsedMs: clock.elapsedMs,
        score: score,
      ),
      title: l.resultGameOver,
      subtitle: l.shooterScore,
      headline: formatNumber(score, l.localeName),
      detail: (u) {
        final best = u.after.bestScore;
        return l.shooterResultDetail(
          best == null ? l.noRecord : formatNumber(best, l.localeName),
          formatNumber(stage, l.localeName),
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

  void _releaseAll() {
    _fingers.clear();
    _bombFinger = null;
    _keys.clear();
  }

  void bomb() {
    if (!_canPlay || !engine.bomb()) return;
    _process();
    _sky.notify();
  }

  // 폭탄 버튼은 이 Listener의 자식이라 먼저 불린다.
  void _down(PointerDownEvent e) {
    if (e.pointer == _bombFinger || !_canPlay) return;
    _fingers.add(e.pointer);
  }

  void _move(PointerMoveEvent e) {
    if (!_canPlay || _fingers.isEmpty || _fingers.first != e.pointer) return;
    final k = _dragGain / _scale;
    engine.moveBy(e.delta.dx * k, e.delta.dy * k);
  }

  void _up(PointerEvent e) {
    _fingers.remove(e.pointer);
    if (_bombFinger == e.pointer) _bombFinger = null;
  }

  static final _moveKeys = {
    LogicalKeyboardKey.arrowLeft: const Offset(-1, 0),
    LogicalKeyboardKey.arrowRight: const Offset(1, 0),
    LogicalKeyboardKey.arrowUp: const Offset(0, -1),
    LogicalKeyboardKey.arrowDown: const Offset(0, 1),
  };

  void _steerByKeys(double seconds) {
    var way = Offset.zero;
    for (final k in _keys) {
      way += _moveKeys[k]!;
    }
    if (way == Offset.zero) return;
    way = way / way.distance * (_keySpeed * seconds);
    engine.moveBy(way.dx, way.dy);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (_moveKeys.containsKey(key)) {
      if (event is KeyUpEvent) {
        _keys.remove(key);
      } else if (_canPlay) {
        _keys.add(key);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) bomb();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
      if (event is KeyDownEvent && !isOver) {
        unawaited(_scaffoldKey.currentState?.openPause());
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---- 화면 ----

  @override
  Widget build(BuildContext context) {
    buildCount++;
    final l = AppLocalizations.of(context);
    final stage = formatNumber(engine.stage, l.localeName);
    // 위 막대 버튼에 포커스가 있어도 화살표·Space가 게임 동작이 되게
    // 화면 전체를 감싼다(블록 내리기와 같음).
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: GameScaffold(
        key: _scaffoldKey,
        game: _scope.gameOf(GameId.shooter),
        clock: clock,
        infoLeft: '',
        infoBar: Row(
          children: [
            Expanded(
              child: Text(
                engine.boss == null
                    ? l.shooterStage(stage)
                    : l.shooterStageBoss(stage),
                style: GameText.info,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  formatNumber(engine.score, l.localeName),
                  key: const ValueKey('shooter-score'),
                  semanticsLabel:
                      '${l.shooterScore} '
                      '${formatNumber(engine.score, l.localeName)}',
                  style: _scoreStyle,
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
        isOver: isOver,
        pauseOnInactive: true,
        rulesWhenOver: false,
        onPausedChanged: _onPaused,
        onSave: _save,
        onNewGame: _newGame,
        board: Expanded(
          child: Focus(autofocus: true, child: _playArea(context, l)),
        ),
      ),
    );
  }

  static const _scoreStyle = TextStyle(
    fontFamily: GameText.family,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 24 / 20,
    color: GameColors.ink,
    fontFeatures: GameText.tabular,
  );

  /// 판과 그 아래 전부: 어디를 밀어도 움직인다.
  Widget _playArea(BuildContext context, AppLocalizations l) {
    return Listener(
      key: const ValueKey('shooter-area'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: Semantics(
                label: l.shooterBoard,
                container: true,
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: 1,
                  child: AspectRatio(
                    aspectRatio: skyW / skyH,
                    child: LayoutBuilder(
                      builder: (context, box) {
                        _scale = max(0.01, box.maxWidth / skyW);
                        return ImpactBox(
                          impact: _impact,
                          child: RepaintBoundary(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ColoredBox(
                                color: GameColors.surface,
                                child: CustomPaint(
                                  key: const ValueKey('shooter-sky'),
                                  painter: ShooterBoardPainter(
                                    engine: engine,
                                    sky: _sky,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    label: l.shooterPlanesCount(engine.planes),
                    excludeSemantics: true,
                    child: PlanesLeft(
                      count: engine.planes,
                      label: l.shooterPlanes,
                    ),
                  ),
                ),
                Transform.translate(
                  // 버튼 동그라미의 오른쪽 끝을 판 끝에 맞춘다.
                  offset: const Offset(10, 0),
                  child: BombButton(
                    key: const ValueKey('shooter-bomb'),
                    label: l.shooterBomb(engine.bombs),
                    enabled: !isOver && engine.bombs > 0,
                    onPressed: bomb,
                    onPointer: (p) => _bombFinger = p,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l.shooterHint,
              style: GameText.hint,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
