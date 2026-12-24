import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/game_clock.dart';
import '../../core/game_id.dart';
import '../../core/records.dart';
import '../../core/save_store.dart';
import '../../core/sound.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/game_scaffold.dart';
import '../registry.dart';
import 'finale_paint.dart';
import 'finale_panels.dart';
import 'finale_run.dart';
import 'finale_sound.dart';
import 'finale_scene.dart';
import 'finale_stage.dart';
import 'finale_text.dart';

/// 마지막 게임 화면(Figma 21~31).
///
/// 진행 → 문(화면이 돈다) → 다음 스테이지 … → 한 바퀴.
/// 잡히면 같은 스테이지부터 다시 한다. 저장은 스테이지 단위.
class FinalePage extends StatefulWidget {
  const FinalePage({super.key, required this.launch, this.random});

  final GameLaunch launch;

  /// 테스트에서 `Random(seed)` 주입. null이면 `Random()`.
  final Random? random;

  @override
  State<FinalePage> createState() => FinalePageState();
}

class FinalePageState extends State<FinalePage>
    with SingleTickerProviderStateMixin {
  FinaleRun run = const FinaleRun();
  late FinaleStage stage;
  late GameClock clock;

  /// 고른 스테이지만 해 보는 중(기록·저장하지 않음).
  bool practice = false;

  late final Random _random = widget.random ?? Random();
  late final Ticker _ticker;
  final FinaleScene scene = FinaleScene();
  final ValueNotifier<String?> _line = ValueNotifier(null);
  final GlobalKey<GameScaffoldState> _scaffoldKey = GlobalKey();
  final FocusNode _boardFocus = FocusNode(debugLabel: 'finale-board');

  Duration _last = Duration.zero;
  bool _ready = false;
  bool _busy = false;

  /// 한 바퀴 결과.
  int _lapJustDone = 1;
  int _lapMs = 0, _bestMs = 0;
  bool _newBest = false;

  /// 페이지 build 횟수(매 프레임 build가 없는지 확인).
  @visibleForTesting
  int buildCount = 0;

  static const _doorSeconds = 1.5;
  static const _doorStillSeconds = 0.6;

  /// 잡힌 직후 연달아 누르던 손가락이 버튼을 누르지 않게 기다리는 시간.
  static const _failedSeconds = 0.45;

  /// 잡힌 뒤 아직 떨어지는 것을 보여 주는 중인지.
  bool _falling = false;

  FinalePhase get phase => scene.phase;
  bool get _over => phase != FinalePhase.play && phase != FinalePhase.door;

  AppScope get _scope => AppScope.of(context);
  GameRecord get _record => _scope.records.of(GameId.finale);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    clock = GameClock();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    scene.still = MediaQuery.disableAnimationsOf(context);
    if (_ready) {
      // 언어가 바뀌면 안내 글도 새로.
      if (!_over) _updateLine();
      return;
    }
    _ready = true;
    switch (widget.launch) {
      case NewGame():
        _open();
      case ResumeGame(:final save):
        final saved = FinaleRun.fromJson(save.state);
        if (saved == null) {
          // 손상된 저장: 지우고 새로 시작.
          unawaited(_scope.saves.delete(GameId.finale));
          _open();
        } else {
          run = saved;
          clock.dispose();
          clock = GameClock(initialMs: save.elapsedMs);
          _begin();
        }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    scene.dispose();
    _line.dispose();
    _boardFocus.dispose();
    super.dispose();
  }

  /// [finalePickLaps]바퀴를 끝낸 적이 있으면 고르기부터, 아니면 1바퀴부터.
  void _open() {
    final done = _record.named(lapBucket(finalePickLaps)).bestMs;
    if (done != null) {
      stage = createStage(StageId.blocks, 1, _random);
      scene
        ..stage = null
        ..phase = FinalePhase.pick;
      _line.value = null;
      return;
    }
    run = FinaleRun.start(_random);
    _begin();
  }

  // ---- 스테이지 ----

  void _setStage(FinaleRun r) {
    run = r;
    stage = createStage(r.stage, r.lap, _random)..pace = r.pace;
    scene
      ..stage = stage
      ..kick.stop();
  }

  /// 지금 [run]의 스테이지를 처음부터 시작한다.
  void _begin() {
    _setStage(run);
    scene
      ..phase = FinalePhase.play
      ..t = 0;
    _startTime();
    _updateLine();
    unawaited(_keep());
  }

  void _startTime() {
    clock.start();
    _last = Duration.zero;
    // 아직 돌고 있을 수 있다. 시간을 0부터 다시 센다.
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  void _restart([Object? _]) {
    if (!mounted) return;
    practice = false;
    run = const FinaleRun();
    final old = clock;
    setState(() {
      clock = GameClock();
      _open();
    });
    old.dispose();
  }

  /// 고르기 화면에서 [lap]바퀴를 처음부터 시작한다.
  void _startLap(int lap) {
    practice = false;
    run = FinaleRun.start(_random, lap);
    final old = clock;
    setState(() {
      clock = GameClock();
      _begin();
    });
    old.dispose();
  }

  void _pick(int lap, StageId id) {
    practice = true;
    run = FinaleRun(lap: lap, stage: id);
    setState(_begin);
  }

  void _retry() => setState(_begin);

  void _toPicker() {
    _ticker.stop();
    clock.pause();
    setState(() => scene.phase = FinalePhase.pick);
    _line.value = null;
  }

  /// 저장하고, 전보다 멀리 왔으면 기록한다.
  Future<void> _keep() async {
    if (practice) return;
    await _save();
    if (!mounted) return;
    final records = _scope.records;
    final best = records.of(GameId.finale).bucket(null).bestScore ?? 0;
    if (run.reached <= best) return;
    await records.submit(
      GameResult(
        game: GameId.finale,
        outcome: GameOutcome.ended,
        elapsedMs: clock.elapsedMs,
        score: run.reached,
      ),
      perDifficulty: false,
    );
  }

  Future<void> _save() async {
    if (practice || !mounted || phase == FinalePhase.pick) return;
    await _scope.saves.save(
      SavedGame(
        game: GameId.finale,
        difficulty: null,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.stage, run.reached),
        state: run.toJson(),
      ),
    );
  }

  // ---- 게임 고리 ----

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    switch (phase) {
      case FinalePhase.play:
        if (!clock.isRunning) return;
        _adoptFinger();
        stage.tick(dt);
        _cues();
        _bump(dt);
        _updateLine();
        if (stage.status == StageStatus.cleared) _cleared();
        if (stage.status == StageStatus.failed) _caught();
      case FinalePhase.door:
        if (!clock.isRunning) return;
        scene.t += dt / (scene.still ? _doorStillSeconds : _doorSeconds);
        if (scene.t >= 1) {
          setState(() {
            scene
              ..phase = FinalePhase.play
              ..from = null
              ..t = 0;
          });
          _updateLine();
        }
      case FinalePhase.failed:
        scene.kick.advance(dt);
        stage.after += max(0, dt);
        if (_falling) {
          // 떨어지는 것이 화면 밖으로 나간 뒤에 어둠이 올라온다.
          if (!stage.settling) setState(() => _falling = false);
          break;
        }
        scene.t = min(1, scene.t + dt / _failedSeconds);
        if (scene.t >= 1) {
          scene.kick.stop();
          setState(_ticker.stop);
        }
      case FinalePhase.lapDone || FinalePhase.pick:
        _ticker.stop();
    }
    scene.notify();
  }

  /// 뛰고 부딪힌 만큼 화면을 민다. '동작 줄이기'면 가만히 둔다.
  void _bump(double dt) {
    final (x, y) = stage.takeBump();
    if (scene.still) {
      scene.kick.stop();
      return;
    }
    if (x != 0 || y != 0) scene.kick.push(x, y);
    scene.kick.advance(dt);
  }

  void _cues() {
    final f = _scope.feedback;
    // 한 장에 같은 일이 여럿 나도 소리는 한 번만 낸다(겹치면 크게 들린다).
    final played = <Sfx>{};
    for (final c in stage.takeCues()) {
      var sfx = stage.isPlaying ? cueSound(stage.id, c) : null;
      if (sfx != null && !played.add(sfx)) sfx = null;
      switch (c) {
        case StageCue.tap:
          f.tap(sfx);
        case StageCue.place:
          f.place(sfx);
        case StageCue.success:
          f.success(sfx);
        case StageCue.danger:
          f.error(sfx);
      }
    }
    // 스테이지가 끝나면 마지막 신호 대신 끝나는 소리 하나만 낸다.
    switch (stage.status) {
      case StageStatus.playing:
        break;
      case StageStatus.cleared:
        f.sound(run.isLast && !practice ? Sfx.complete : Sfx.door);
      case StageStatus.failed:
        f.sound(Sfx.caught);
    }
  }

  void _updateLine() {
    final l = AppLocalizations.of(context);
    _line.value = phase == FinalePhase.door
        ? (scene.still ? null : l.finaleDoorGuide)
        : stageLine(l, stage);
  }

  /// 문에 들어감.
  void _cleared() {
    _pointer = null;
    if (practice) {
      _toPicker();
      return;
    }
    if (run.isLast) {
      unawaited(_lapDone());
      return;
    }
    final from = stage;
    setState(() {
      _setStage(run.next(_random));
      scene
        ..from = from
        ..phase = FinalePhase.door
        ..t = 0
        ..turn = -scene.turn;
    });
    _updateLine();
    unawaited(_keep());
  }

  void _caught() {
    _pointer = null;
    clock.pause();
    if (!scene.still) scene.kick.push(4, 11);
    run = run.failed();
    setState(() {
      _falling = stage.settling;
      scene
        ..phase = FinalePhase.failed
        ..t = 0;
    });
    _line.value = null;
    unawaited(_save());
  }

  Future<void> _lapDone() async {
    if (_busy) return;
    _busy = true;
    clock.pause();
    _ticker.stop();
    final lap = run.lap;
    final ms = clock.elapsedMs;
    final old = clock;
    setState(() {
      _lapMs = _bestMs = ms;
      _newBest = false;
      scene.phase = FinalePhase.lapDone;
      // 다음 바퀴는 새 시계로 처음부터 잰다.
      clock = GameClock();
      run = run.next(_random);
    });
    old.dispose();
    _line.value = null;
    scene.notify();
    final scope = _scope;
    // 다음 바퀴 자리를 먼저 저장해, 여기서 앱을 꺼도 이어진다.
    if (lap >= finaleLaps) {
      await scope.saves.delete(GameId.finale);
    } else {
      await _save();
    }
    final update = await scope.records.submit(
      GameResult(
        game: GameId.finale,
        bucket: lapBucket(lap),
        outcome: GameOutcome.won,
        elapsedMs: ms,
      ),
      perDifficulty: true,
    );
    _busy = false;
    if (!mounted) return;
    setState(() {
      _bestMs = update.after.bestMs ?? ms;
      _newBest = update.isNewBest;
      _lapJustDone = lap;
    });
  }

  void _afterLap() {
    if (_busy) return;
    if (_lapJustDone >= finaleLaps) {
      _toPicker();
    } else {
      setState(_begin);
    }
  }

  void _onPaused(bool paused) {
    if (paused) {
      _ticker.stop();
      _pointer = null;
      stage.pointerCancel();
      return;
    }
    if (_over || !clock.isRunning || _ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  // ---- 입력 ----

  int? _pointer;

  /// 화면에 닿아 있는 모든 손가락(누른 순서대로).
  final Map<int, Offset> _fingers = {};
  Offset _down = Offset.zero, _swipeFrom = Offset.zero, _at = Offset.zero;
  Duration _downTime = Duration.zero;
  bool _moved = false;
  WorldFit? _fit;

  bool get _canPlay => phase == FinalePhase.play && clock.isRunning;

  /// 이만큼 움직이면 밀기(세계 px).
  static const _swipeLength = 16.0;

  void _onDown(PointerDownEvent e) {
    final fit = _fit;
    _fingers[e.pointer] = e.localPosition;
    if (!_canPlay || fit == null) return;
    if (_pointer != null && !stage.manyFingers) return;
    _pointer = e.pointer;
    _at = _down = _swipeFrom = fit.toWorld(e.localPosition);
    _downTime = e.timeStamp;
    _moved = false;
    stage.pointerDown(_at.dx, _at.dy);
  }

  /// 따르던 손가락이 없으면 아직 닿아 있는 손가락을 이어받는다.
  void _adoptFinger() {
    final fit = _fit;
    if (_pointer != null || _fingers.isEmpty || !_canPlay || fit == null) {
      return;
    }
    final last = _fingers.entries.last;
    _pointer = last.key;
    _at = _down = _swipeFrom = fit.toWorld(last.value);
    // 이어받은 손가락을 떼는 것은 '누름'이 아니다.
    _moved = true;
    stage.pointerResume(_at.dx, _at.dy);
  }

  void _onMove(PointerMoveEvent e) {
    final fit = _fit;
    if (_fingers.containsKey(e.pointer)) _fingers[e.pointer] = e.localPosition;
    if (e.pointer != _pointer || fit == null || !_canPlay) return;
    final p = fit.toWorld(e.localPosition);
    final d = p - _at;
    _at = p;
    if ((p - _down).distance > 12) _moved = true;
    stage.pointerMove(p.dx, p.dy, d.dx, d.dy);
    final s = p - _swipeFrom;
    if (s.distance >= _swipeLength) {
      // 떼지 않고 이어서 밀어도 방향을 바꿀 수 있다.
      _swipeFrom = p;
      stage.swipe(Dir.of(s.dx, s.dy));
    }
  }

  void _onUp(PointerUpEvent e) {
    final fit = _fit;
    _fingers.remove(e.pointer);
    if (e.pointer != _pointer || fit == null) return;
    _pointer = null;
    if (!_canPlay) return;
    final p = fit.toWorld(e.localPosition);
    stage.pointerUp(p.dx, p.dy);
    if (!_moved &&
        e.timeStamp - _downTime < const Duration(milliseconds: 400)) {
      stage.tap(p.dx, p.dy);
    }
  }

  void _onCancel(PointerCancelEvent e) {
    _fingers.remove(e.pointer);
    if (e.pointer != _pointer) return;
    _pointer = null;
    stage.pointerCancel();
  }

  static final _keys = {
    LogicalKeyboardKey.arrowLeft: StageKey.left,
    LogicalKeyboardKey.arrowRight: StageKey.right,
    LogicalKeyboardKey.arrowUp: StageKey.up,
    LogicalKeyboardKey.arrowDown: StageKey.down,
    LogicalKeyboardKey.space: StageKey.action,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (_over) {
      // 버튼으로 옮기지 않았으면 Enter·Space가 가장 큰 버튼이다.
      final go =
          event is KeyDownEvent &&
          _boardFocus.hasPrimaryFocus &&
          (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space);
      if (!go) return KeyEventResult.ignored;
      if (phase == FinalePhase.failed && scene.t >= 1) _retry();
      if (phase == FinalePhase.lapDone) _afterLap();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
      if (event is KeyDownEvent) {
        unawaited(_scaffoldKey.currentState?.openPause());
      }
      return KeyEventResult.handled;
    }
    final k = _keys[key];
    if (k == null) return KeyEventResult.ignored;
    // 버튼에 초점이 있으면 Space는 그 버튼의 것이다.
    if (k == StageKey.action && !_boardFocus.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    if (event is KeyUpEvent) {
      stage.keyUp(k);
    } else if (_canPlay && (event is KeyDownEvent || stage.keyRepeats)) {
      stage.keyDown(k);
    }
    return KeyEventResult.handled;
  }

  // ---- 화면 ----

  bool get _dark => switch (phase) {
    FinalePhase.play => isDarkStage(stage.id),
    FinalePhase.lapDone => false,
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    buildCount++;
    final l = AppLocalizations.of(context);
    final picking = phase == FinalePhase.pick;
    final rule = stageLapRule(l, run.stage, run.lap);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: GameScaffold(
        key: _scaffoldKey,
        game: _scope.gameOf(GameId.finale),
        clock: clock,
        infoLeft: '',
        isOver: _over,
        pauseOnInactive: true,
        onPausedChanged: _onPaused,
        onSave: _save,
        onNewGame: _restart,
        fullScreen: FullScreenLook(
          title: switch (phase) {
            FinalePhase.pick => l.finalePick,
            FinalePhase.lapDone => l.finaleLast,
            _ => stageName(l, run.stage),
          },
          dark: _dark,
          rules: picking || phase == FinalePhase.lapDone
              ? null
              : [
                  stageGuide(l, run.stage),
                  if (run.stage == StageId.omok) l.finaleOmokFive,
                  ?rule,
                  l.finaleRule1,
                  l.finaleRule3,
                ],
          below: picking
              ? const SizedBox.shrink()
              : FinaleHeader(
                  lap: phase == FinalePhase.lapDone ? _lapShown : run.lap,
                  place: phase == FinalePhase.lapDone
                      ? finaleDoors + 1
                      : run.place,
                  dark: _dark,
                  line: _line,
                ),
        ),
        board: LayoutBuilder(builder: _board),
      ),
    );
  }

  int get _lapShown => _busy ? run.lap : _lapJustDone;

  Widget _board(BuildContext context, BoxConstraints box) {
    final nextLap = nextNewLap(_record);
    final l = AppLocalizations.of(context);
    final size = box.biggest;
    final header =
        MediaQuery.viewPaddingOf(context).top +
        FinaleHeader.heightOf(MediaQuery.textScalerOf(context));
    final fit = _fit = WorldFit.of(size, header);
    final best = _scope.records.of(GameId.finale).bucket(null).bestScore;
    return Stack(
      fit: StackFit.expand,
      children: [
        Focus(
          focusNode: _boardFocus,
          autofocus: true,
          child: Semantics(
            label: _over
                ? null
                : '${stageName(l, run.stage)}. ${stageGuide(l, run.stage)}',
            child: Listener(
              key: const ValueKey('finale-board'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: _onDown,
              onPointerMove: _onMove,
              onPointerUp: _onUp,
              onPointerCancel: _onCancel,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: size,
                  painter: FinalePainter(scene, fit),
                ),
              ),
            ),
          ),
        ),
        if (phase == FinalePhase.failed && !_falling)
          _FailedSlide(
            still: scene.still,
            top: max(header + 40, size.height * 0.43),
            // 어둠이 다 올라온 뒤부터 누를 수 있다.
            ready: scene.t >= 1,
            child: FinaleFailedPanel(
              run: run,
              farthest: practice ? null : best,
              onRetry: _retry,
              onHome: () => unawaited(_scaffoldKey.currentState?.leave()),
              onPick: practice ? _toPicker : null,
            ),
          ),
        if (phase == FinalePhase.lapDone && !_busy)
          FinaleLapPanel(
            lap: _lapJustDone,
            timeMs: _lapMs,
            bestMs: _bestMs,
            isNewBest: _newBest,
            onNext: _afterLap,
            onHome: () => unawaited(_scaffoldKey.currentState?.leave()),
          ),
        if (phase == FinalePhase.pick)
          Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.viewPaddingOf(context).top + 56,
            ),
            child: FinalePicker(
              // 아직 끝내지 않은 바퀴는 고르지 않고 처음부터 돈다.
              laps: nextLap == null ? finaleLaps : nextLap - 1,
              nextLap: nextLap,
              initialLap: run.lap,
              onPick: _pick,
              onStart: _startLap,
            ),
          ),
      ],
    );
  }
}

/// 잡혔을 때 아래에서 올라오는 어둠.
class _FailedSlide extends StatelessWidget {
  const _FailedSlide({
    required this.top,
    required this.ready,
    required this.still,
    required this.child,
  });

  final double top;
  final bool ready, still;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: top,
    bottom: 0,
    child: IgnorePointer(
      ignoring: !ready,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 0 : 1, end: 0),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        builder: (context, v, child) =>
            FractionalTranslation(translation: Offset(0, v), child: child),
        child: child,
      ),
    ),
  );
}
