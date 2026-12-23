import 'dart:async';
import 'dart:math';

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
import '../../widgets/game_scaffold.dart';
import '../../widgets/result_dialog.dart';
import '../../widgets/tool_button.dart';
import '../registry.dart';
import 'solitaire_board.dart';
import 'solitaire_engine.dart';

/// 솔리테어 화면(Figma 14).
class SolitairePage extends StatefulWidget {
  const SolitairePage({super.key, required this.launch, this.random});

  final GameLaunch launch;

  /// 섞기용 무작위(테스트에서 `Random(seed)` 주입). null이면 `Random()`.
  final Random? random;

  @override
  State<SolitairePage> createState() => SolitairePageState();
}

/// 이긴 뒤 결과 카드를 띄우기까지 판을 보여 주는 시간.
const Duration solitaireResultDelay = Duration(milliseconds: 600);

/// 자동 정리에서 카드가 모으는 곳으로 날아가는 시간.
const Duration solitaireFlyDuration = Duration(milliseconds: 250);

class SolitairePageState extends State<SolitairePage> {
  late SolitaireEngine engine;
  late GameClock clock;
  bool isOver = false;

  /// 틀이 게임을 멈춘 동안(시트) 입력을 받지 않는다.
  bool _paused = false;

  /// 카드 움직임 시간(자동 정리 때만 길게).
  Duration _fly = solitaireMoveDuration;

  late final Random _random = widget.random ?? Random();
  final GlobalKey<GameScaffoldState> _scaffoldKey = GlobalKey();

  /// 결과 카드를 띄울 타이머(판을 잠깐 보여 준 뒤).
  Timer? _resultTimer;

  /// 결과 카드 전에 페이지가 닫히면 기록만 넣기 위해 들고 있는 결과.
  GameResult? _pendingResult;
  RecordsStore? _records;

  @override
  void initState() {
    super.initState();
    switch (widget.launch) {
      case NewGame():
        _start();
        _afterFrame(() {
          _scope.feedback.sound(Sfx.shuffle);
          return _save();
        });
      case ResumeGame(:final save):
        final restored = SolitaireEngine.fromJson(save.state);
        if (restored == null) {
          // 손상된 저장: 지우고 새 판으로.
          _start();
          _afterFrame(() async {
            await _scope.saves.delete(GameId.solitaire);
            await _save();
          });
        } else {
          engine = restored;
          // 턴제라 멈춤 시트 없이 바로 이어 한다(스도쿠와 같음).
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
    engine = SolitaireEngine.deal(_random);
    clock = GameClock()..start();
    isOver = false;
    _fly = solitaireMoveDuration;
    _resultTimer?.cancel();
    _resultTimer = null;
    _pendingResult = null;
  }

  void _newGame([Object? _]) {
    final old = clock;
    setState(_start);
    old.dispose();
    _scope.feedback.sound(Sfx.shuffle);
    unawaited(_save());
  }

  @override
  void dispose() {
    _resultTimer?.cancel();
    // 결과 카드 전에 나갔으면 기록만 넣는다(저장은 이미 지웠다).
    final pending = _pendingResult;
    if (pending != null) {
      unawaited(_records?.submit(pending, perDifficulty: false));
    }
    clock.dispose();
    super.dispose();
  }

  AppScope get _scope => AppScope.of(context);

  bool get _routeActive => ModalRoute.of(context)?.isActive ?? true;

  bool get _routeCurrent => ModalRoute.of(context)?.isCurrent ?? true;

  bool get _canPlay => !isOver && !_paused;

  Future<void> _save() async {
    if (isOver || engine.isWon || !mounted) return;
    await _scope.saves.save(
      SavedGame(
        game: GameId.solitaire,
        difficulty: null,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.cardsLeft, engine.cardsLeft),
        state: engine.toJson(),
      ),
    );
  }

  // ---- 입력 ----

  /// 덱 탭: 한 장 넘기기 / 다시 뒤집기.
  void drawStock() {
    if (!_canPlay || !engine.drawOrRecycle()) return;
    _scope.feedback.tap(Sfx.deal);
    _changed();
  }

  /// 카드 탭: 갈 수 있는 곳으로 자동 이동(없으면 아무것도 안 함).
  void tapCard(int pile, int index) {
    if (!_canPlay || !engine.tap(pile, index)) return;
    _scope.feedback.place(Sfx.card);
    _changed();
  }

  /// 끌어서 놓기.
  bool dropCards(int from, int index, int to) {
    if (!_canPlay || !engine.move(from, index, to)) return false;
    _scope.feedback.place(Sfx.card);
    _changed();
    return true;
  }

  void _undo() {
    if (!_canPlay || !engine.undo()) return;
    _scope.feedback.tap(Sfx.back);
    setState(() {});
    unawaited(_save());
  }

  /// 자동 정리: 남은 카드를 모두 모으는 곳으로 날린다.
  void autoFinish() {
    if (!_canPlay || !engine.canAutoFinish) return;
    _fly = solitaireFlyDuration;
    engine.autoFinish();
    _changed();
  }

  void _changed() {
    if (engine.isWon) {
      _end();
      return;
    }
    setState(() {});
    unawaited(_save());
  }

  /// 이김: 입력·자동 저장을 막고, 판을 보여 준 뒤 결과 카드.
  void _end() {
    clock.pause();
    final scope = _scope;
    scope.feedback.success();
    setState(() => isOver = true);
    _records = scope.records;
    _pendingResult = GameResult(
      game: GameId.solitaire,
      outcome: GameOutcome.won,
      elapsedMs: clock.elapsedMs,
      moves: engine.moves,
    );
    // 끝난 판이 이어 하기로 살아나지 않게 바로 지운다.
    unawaited(scope.saves.delete(GameId.solitaire));
    _resultTimer = Timer(solitaireResultDelay, () => unawaited(_finish()));
  }

  Future<void> _finish() async {
    _resultTimer = null;
    final result = _pendingResult;
    // 이미 나가는 중이면(뒤로) 카드는 띄우지 않고, dispose가 기록만 넣는다.
    if (!mounted || result == null || !_routeActive) return;
    if (!_routeCurrent) {
      // 규칙 시트 등이 위에 있으면 닫힌 뒤에 카드를 띄운다.
      _resultTimer = Timer(solitaireResultDelay, () => unawaited(_finish()));
      return;
    }
    _pendingResult = null;
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    final choice = await finishGame(
      context,
      clock: clock,
      result: result,
      title: l.resultWon,
      headline: formatClock(result.elapsedMs),
      detail: (u) => l.solitaireResultDetail(
        formatNumber(result.moves ?? 0, locale),
        u.after.bestMs == null ? l.noRecord : formatClock(u.after.bestMs!),
      ),
    );
    if (!mounted) return;
    if (choice.action == ResultAction.home) {
      Navigator.of(context).pop();
    } else {
      _newGame();
    }
  }

  // ---- 키보드 ----

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final keys = HardwareKeyboard.instance;
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.keyD) {
      drawStock();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.keyU ||
        (key == LogicalKeyboardKey.keyZ &&
            (keys.isControlPressed || keys.isMetaPressed))) {
      _undo();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyA) {
      autoFinish();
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
    final game = _scope.gameOf(GameId.solitaire);
    final canUndo = !isOver && engine.canUndo;
    final canAuto = !isOver && engine.canAutoFinish;
    return GameScaffold(
      key: _scaffoldKey,
      game: game,
      clock: clock,
      infoLeft: l.solitaireMoves(engine.moves),
      hint: l.solitaireHint,
      isOver: isOver,
      onSave: _save,
      onNewGame: _newGame,
      onPausedChanged: (paused) {
        if (mounted) setState(() => _paused = paused);
      },
      board: Expanded(
        child: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: SolitaireBoard(
            engine: engine,
            enabled: _canPlay,
            flyDuration: _fly,
            onStock: drawStock,
            onTapCard: tapCard,
            onDrop: dropCards,
          ),
        ),
      ),
      tools: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: ToolButton(
                key: const ValueKey('solitaire-undo'),
                icon: Icon(
                  Icons.undo,
                  size: 24,
                  color: canUndo ? GameColors.ink : GameColors.border,
                ),
                label: l.toolUndo,
                onPressed: canUndo && !_paused ? _undo : null,
              ),
            ),
            if (canAuto) ...[
              const SizedBox(width: 42),
              Flexible(
                child: ToolButton(
                  key: const ValueKey('solitaire-auto'),
                  icon: const Icon(
                    Icons.done_all,
                    size: 24,
                    color: GameColors.ink,
                  ),
                  label: l.solitaireAutoFinish,
                  onPressed: autoFinish,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
