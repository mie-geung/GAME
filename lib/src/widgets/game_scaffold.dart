import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/difficulty.dart';
import '../core/format.dart';
import '../core/game_clock.dart';
import '../core/music.dart';
import '../games/registry.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import 'difficulty_sheet.dart';
import 'game_icons.dart';
import 'pause_sheet.dart';
import 'rules_sheet.dart';

/// 판이 화면 전체를 채우고 위 막대가 그 위에 뜨는 모양(마지막 게임).
class FullScreenLook {
  const FullScreenLook({
    required this.title,
    required this.dark,
    required this.below,
    this.rules,
  });

  /// 위 막대 제목(스테이지 이름).
  final String title;

  /// 어두운 화면이면 위 막대 글자와 아이콘이 흰색.
  final bool dark;

  /// 위 막대 바로 아래(진행 줄과 안내).
  final Widget below;

  /// 규칙 시트의 줄. 없으면 게임 규칙.
  final List<String>? rules;
}

/// 모든 게임 화면의 공통 틀.
///
/// 위 막대(뒤로·이름·?·멈춤), 정보 줄(왼쪽 글·오른쪽 시간), 판, 도구, 안내 한 줄.
/// 시트를 열면 시계를 멈추고 닫으면 다시 돌린다. 앱이 가려지면 저장하고,
/// 돌아오면 멈춤 시트(04)를 띄운다. 끝난 판([isOver])이면 저장·멈춤을 하지 않는다.
class GameScaffold extends StatefulWidget {
  const GameScaffold({
    super.key,
    required this.game,
    required this.clock,
    required this.infoLeft,
    required this.board,
    required this.isOver,
    required this.onSave,
    required this.onNewGame,
    this.tools,
    this.hint,
    this.difficulty,
    this.onPausedChanged,
    this.pauseOnInactive = false,
    this.rulesWhenOver = true,
    this.showInfo = true,
    this.infoLeading,
    this.infoBar,
    this.fullScreen,
  }) : assert(
         infoBar == null || (showInfo && infoLeading == null),
         'infoBar는 showInfo·infoLeading과 함께 쓰지 않는다',
       );

  final GameInfo game;

  /// 게임 시간(페이지가 만들고 dispose 한다).
  final GameClock clock;

  /// 정보 줄 왼쪽: 난이도 이름 또는 "점수 1,240".
  final String infoLeft;

  /// 판. Column에 바로 들어가므로 `Expanded`로 감싸도 된다.
  final Widget board;

  /// 아래 도구 줄.
  final Widget? tools;

  /// 맨 아래 안내 한 줄.
  final String? hint;

  /// 지금 난이도(새 게임 시트에서 미리 선택).
  final Difficulty? difficulty;

  /// 끝난 판이면 true: 저장·멈춤 시트를 하지 않는다.
  final bool isOver;

  /// 지금 상태 저장.
  final Future<void> Function() onSave;

  /// 새 판 시작. 시계는 페이지가 새로 시작한다.
  final void Function(Difficulty? difficulty) onNewGame;

  /// 틀이 게임을 멈추거나(true) 다시 돌릴 때(false). 블록 내리기 Ticker용.
  final void Function(bool paused)? onPausedChanged;

  /// 앱이 잠깐 가려질 때(inactive)도 멈출지. 블록 내리기만 true.
  final bool pauseOnInactive;

  /// 끝난 판([isOver])에서도 규칙 시트를 열 수 있는지.
  /// 끝나자마자 결과 카드가 뜨는 실시간 게임은 false: 카드가 뜨기 직전에 연
  /// 시트가 카드 밑에 남으면, '다시 하기'를 눌렀을 때 시트에 가린 채 판이 흐른다.
  final bool rulesWhenOver;

  /// 정보 줄(왼쪽 글·시간)을 보일지. false면 높이 20 빈칸(Figma 11 블록 내리기).
  /// 시계는 보이지 않아도 그대로 잰다(저장·이어 하기 카드).
  final bool showInfo;

  /// 정보 줄 왼쪽 글 앞에 놓을 작은 위젯(지뢰 찾기 깃발 아이콘).
  /// 글과 뜻이 같으므로 화면 읽기에서는 뺀다.
  final Widget? infoLeading;

  /// 정보 줄 안을 통째로 바꿀 위젯(오목: 돌 표시 + 차례 알약).
  /// 주면 왼쪽 글·시간 글자를 그리지 않는다(시계는 그대로 잰다).
  final Widget? infoBar;

  /// 주면 판([board])이 화면 전체를 채운다. 정보 줄·도구·안내는 쓰지 않는다.
  final FullScreenLook? fullScreen;

  @override
  State<GameScaffold> createState() => GameScaffoldState();
}

class GameScaffoldState extends State<GameScaffold> {
  late final AppLifecycleListener _lifecycle;

  /// 시트·대화상자가 열려 있는지.
  bool _overlayOpen = false;

  /// 틀이 시계를 멈췄고, 다시 돌려야 하는지.
  bool _shouldResume = false;

  /// 앱으로 돌아오면 멈춤 시트를 띄울지.
  bool _pauseWhenBack = false;

  bool _leaving = false;

  GameMusic? _music;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _onInactive,
      onHide: _onHide,
      onResume: _onResume,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_music != null) return;
    _music = AppScope.of(context).music..enter(this, widget.game.id);
  }

  @override
  void dispose() {
    _music?.leave(this);
    _lifecycle.dispose();
    super.dispose();
  }

  /// 저장. 페이지의 저장이 실패(예외)해도 앱이 멈추거나 화면에 갇히지 않게 잡는다.
  Future<void> _safeSave() async {
    try {
      await widget.onSave();
    } on Object catch (e) {
      debugPrint('게임 저장 실패: ${widget.game.id.name} $e');
    }
  }

  // ---- 시계 ----

  void _hold() {
    if (!widget.clock.isRunning) return;
    widget.clock.pause();
    _shouldResume = true;
    widget.onPausedChanged?.call(true);
  }

  void _release() {
    final resume = _shouldResume;
    _shouldResume = false;
    if (!resume || widget.isOver || !mounted) return;
    widget.clock.start();
    widget.onPausedChanged?.call(false);
  }

  // ---- 앱 생명주기 ----

  void _onInactive() {
    if (widget.isOver) return;
    if (widget.pauseOnInactive && !_overlayOpen && widget.clock.isRunning) {
      _hold();
      _pauseWhenBack = true;
    }
    unawaited(_safeSave());
  }

  void _onHide() {
    if (widget.isOver) return;
    if (widget.clock.isRunning) {
      _hold();
      if (!_overlayOpen) _pauseWhenBack = true;
    }
    unawaited(_safeSave());
  }

  void _onResume() {
    if (!_pauseWhenBack) return;
    _pauseWhenBack = false;
    if (widget.isOver || _overlayOpen || !mounted) return;
    unawaited(openPause());
  }

  // ---- 버튼 ----

  /// ?: 규칙 시트(03).
  Future<void> openRules() async {
    if (_overlayOpen || _leaving) return;
    if (widget.isOver && !widget.rulesWhenOver) return;
    _hold();
    _overlayOpen = true;
    await showRulesSheet(context, widget.game, rules: widget.fullScreen?.rules);
    _overlayOpen = false;
    _release();
  }

  /// ‖: 멈춤 시트(04).
  Future<void> openPause() async {
    // 나가려고 저장하는 사이에 시트를 열면, 화면 대신 시트가 닫히고
    // 뒤로도 듣지 않는 화면에 갇힌다.
    if (_overlayOpen || _leaving || widget.isOver) return;
    _hold();
    _overlayOpen = true;
    _music?.hold(this, true);
    final action = await showPauseSheet(context);
    _overlayOpen = false;
    if (!mounted) return;
    switch (action) {
      case PauseAction.resume:
        _music?.hold(this, false);
        _release();
      case PauseAction.newGame:
        // 난이도를 고르는 동안에도 판은 멈춰 있으니 음악도 조용히 둔다.
        await _newGame();
        _music?.hold(this, false);
      case PauseAction.backToHome:
        await leave();
    }
  }

  Future<void> _newGame() async {
    if (widget.game.hasDifficulty) {
      _overlayOpen = true;
      final d = await showDifficultySheet(
        context,
        game: widget.game,
        initial: widget.difficulty,
      );
      _overlayOpen = false;
      if (!mounted) return;
      if (d == null) {
        _release();
        return;
      }
      _startNew(d);
    } else {
      _startNew(null);
    }
  }

  /// 새 판을 열고, 멈춤(true)을 알렸던 것을 풀어(false) 짝을 맞춘다.
  void _startNew(Difficulty? d) {
    final wasHeld = _shouldResume;
    _shouldResume = false;
    widget.onNewGame(d);
    if (wasHeld) widget.onPausedChanged?.call(false);
  }

  /// 뒤로·처음으로: 끝나지 않은 판이면 저장하고 나간다.
  Future<void> leave() async {
    if (_leaving) return;
    _leaving = true;
    _music?.leave(this);
    if (!widget.isOver) {
      widget.clock.pause();
      await _safeSave();
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final look = widget.fullScreen;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(leave());
      },
      child: look != null
          ? _buildFullScreen(context, look)
          : Scaffold(
              backgroundColor: GameColors.background,
              body: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopBar(
                      title: widget.game.name(l),
                      onBack: () => unawaited(leave()),
                      onRules: () => unawaited(openRules()),
                      onPause: widget.isOver
                          ? null
                          : () => unawaited(openPause()),
                    ),
                    if (!widget.showInfo)
                      const SizedBox(height: 20)
                    else if (widget.infoBar != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        child: widget.infoBar,
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 15),
                        child: Row(
                          children: [
                            if (widget.infoLeading != null) ...[
                              ExcludeSemantics(child: widget.infoLeading!),
                              const SizedBox(width: 4),
                            ],
                            Expanded(
                              child: Text(
                                widget.infoLeft,
                                style: GameText.info,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ListenableBuilder(
                              listenable: widget.clock,
                              builder: (context, _) => Text(
                                formatClock(widget.clock.elapsedMs),
                                style: GameText.info,
                              ),
                            ),
                          ],
                        ),
                      ),
                    widget.board,
                    if (widget.tools != null) widget.tools!,
                    if (widget.hint != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                        child: Text(
                          widget.hint!,
                          style: GameText.hint,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
                  ],
                ),
              ),
            ),
    );
  }

  /// 판이 화면 전체, 위 막대는 그 위에.
  Widget _buildFullScreen(BuildContext context, FullScreenLook look) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: look.dark ? darkScreenBars : lightScreenBars,
      child: Scaffold(
        backgroundColor: look.dark ? GameColors.night : GameColors.paper,
        body: Stack(
          fit: StackFit.expand,
          children: [
            widget.board,
            SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TopBar(
                    title: look.title,
                    color: look.dark ? GameColors.white : GameColors.ink,
                    onBack: () => unawaited(leave()),
                    onRules: () => unawaited(openRules()),
                    onPause: widget.isOver
                        ? null
                        : () => unawaited(openPause()),
                  ),
                  look.below,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 위 막대(높이 48). 아이콘 버튼은 터치 영역 44×48.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.onBack,
    required this.onRules,
    required this.onPause,
    this.color = GameColors.ink,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onRules;
  final VoidCallback? onPause;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: 48,
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 96),
              child: Center(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: GameText.barTitle.copyWith(color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 4,
            top: 0,
            bottom: 0,
            child: BarIconButton(
              icon: Icons.arrow_back_ios_new,
              iconSize: 20,
              tooltip: l.back,
              onPressed: onBack,
              color: color,
            ),
          ),
          Positioned(
            right: 4,
            top: 0,
            bottom: 0,
            child: Row(
              children: [
                BarIconButton(
                  icon: Icons.help_outline,
                  tooltip: l.rules,
                  onPressed: onRules,
                  color: color,
                ),
                BarIconButton(
                  iconWidget: const GameIcon(LineIcon.pause),
                  tooltip: l.pause,
                  onPressed: onPause,
                  color: color,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 위 막대의 아이콘 버튼(44×48, 라벨 있음).
class BarIconButton extends StatelessWidget {
  const BarIconButton({
    super.key,
    this.icon,
    this.iconWidget,
    required this.tooltip,
    required this.onPressed,
    this.iconSize = 24,
    this.color = GameColors.ink,
  }) : assert(icon != null || iconWidget != null);

  /// Material 아이콘(뒤로, ?).
  final IconData? icon;

  /// 직접 그린 아이콘(멈춤).
  final Widget? iconWidget;
  final String tooltip;
  final VoidCallback? onPressed;
  final double iconSize;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 48,
    child: IconButton(
      onPressed: AppScope.withTap(context, onPressed),
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      iconSize: iconSize,
      color: color,
      icon: iconWidget ?? Icon(icon),
    ),
  );
}
