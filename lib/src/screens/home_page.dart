import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/difficulty.dart';
import '../core/format.dart';
import '../core/game_id.dart';
import '../games/registry.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import '../widgets/difficulty_sheet.dart';
import '../widgets/game_icons.dart';
import 'home_art.dart';
import 'settings_page.dart';

/// 넘기기·점 움직임 시간(Figma 메모: 250ms easeOutCubic).
const Duration _pageDuration = Duration(milliseconds: 250);

/// 01 홈 v2: 게임 하나가 화면 전체에 크게 보이고, 옆으로 밀면 다음 게임.
/// 위 막대(작은 로고·기록과 설정)와 아래 점은 넘겨도 움직이지 않는다.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// 처음 페이지는 한 번만 정한다(게임에서 돌아와도 튀지 않게).
  PageController? _controller;
  int _page = 0;

  /// START를 누른 뒤 게임 화면·시트가 끝날 때까지 다시 누르지 못하게 막는다.
  bool _starting = false;

  /// 게임별 START 포커스. 키보드로 넘길 때 포커스를 새 페이지 START로 옮긴다.
  final Map<GameId, FocusNode> _startFocus = {};

  FocusNode _startFocusOf(GameId id) =>
      _startFocus[id] ??= FocusNode(debugLabel: 'home-start-${id.name}');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    _page = _initialPage();
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller?.dispose();
    for (final node in _startFocus.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// ① 가장 최근에 저장된 판의 게임 ② 마지막으로 본 게임 ③ 첫 게임.
  int _initialPage() {
    final scope = AppScope.of(context);
    final games = scope.enabledGames;
    final ids = [for (final g in games) g.id];
    final latest = scope.saves.latest(ids);
    if (latest != null) return ids.indexOf(latest.game);
    final viewed = scope.home.lastViewed;
    if (viewed != null && ids.contains(viewed)) return ids.indexOf(viewed);
    return 0;
  }

  void _onPageChanged(int i) {
    final scope = AppScope.of(context);
    final games = scope.enabledGames;
    if (i < 0 || i >= games.length) return;
    // 키보드 포커스가 START에 있었다면 새 페이지 START로 옮긴다.
    // (옆 페이지는 포커스에서 빠지므로 그대로 두면 설정 아이콘으로 튄다.)
    final hadStartFocus = _startFocus.values.any((n) => n.hasFocus);
    setState(() => _page = i);
    if (hadStartFocus) {
      final next = _startFocusOf(games[i].id);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) next.requestFocus();
      });
    }
    unawaited(scope.home.setLastViewed(games[i].id));
    if (MediaQuery.accessibleNavigationOf(context)) {
      final l = AppLocalizations.of(context);
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          '${games[i].name(l)}, ${l.homePageSemantics(i + 1, games.length)}',
          Directionality.of(context),
        ),
      );
    }
  }

  /// [i] 페이지로 옮긴다(끝 밖이면 아무것도 안 함).
  void _goTo(int i) {
    final controller = _controller;
    final count = AppScope.of(context).enabledGames.length;
    if (controller == null || !controller.hasClients) return;
    if (i < 0 || i >= count) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpToPage(i);
    } else {
      unawaited(
        controller.animateToPage(
          i,
          duration: _pageDuration,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  Future<void> _start(GameInfo game) async {
    if (_starting) return;
    _starting = true;
    // START를 누른 게임을 기억한다. 판이 끝나 저장이 지워져도
    // 다음에 앱을 열면 이 게임 페이지가 보인다.
    unawaited(AppScope.of(context).home.setLastViewed(game.id));
    try {
      await startGame(context, game);
    } finally {
      if (mounted) _starting = false;
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (ModalRoute.of(context)?.isCurrent == false) {
      return KeyEventResult.ignored;
    }
    final games = AppScope.of(context).enabledGames;
    if (games.isEmpty) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight) {
      _goTo(_page + 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _goTo(_page - 1);
      return KeyEventResult.handled;
    }
    // Enter·Space는 홈 자체에 포커스가 있을 때만 START로 쓴다.
    // 설정 아이콘이나 START에 포커스가 있으면 그 버튼이 직접 눌리게 둔다
    // (여기서 먼저 가로채면 설정 아이콘에서 Enter를 눌러도 게임이 열린다).
    if (event is KeyDownEvent &&
        node.hasPrimaryFocus &&
        (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter ||
            key == LogicalKeyboardKey.space)) {
      unawaited(_start(games[_page.clamp(0, games.length - 1)]));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final games = AppScope.of(context).enabledGames;
    final page = games.isEmpty ? 0 : _page.clamp(0, games.length - 1);
    return Scaffold(
      backgroundColor: GameColors.background,
      body: SafeArea(
        child: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: Column(
            children: [
              const _TopBar(),
              Expanded(
                child: games.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            l.homeEmpty,
                            style: GameText.small,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ScrollConfiguration(
                        // 데스크톱에서도 마우스로 끌어 넘길 수 있게.
                        behavior: ScrollConfiguration.of(context).copyWith(
                          dragDevices: const {
                            PointerDeviceKind.touch,
                            PointerDeviceKind.mouse,
                            PointerDeviceKind.trackpad,
                            PointerDeviceKind.stylus,
                          },
                        ),
                        child: PageView.builder(
                          key: const ValueKey('home-pager'),
                          controller: _controller,
                          itemCount: games.length,
                          allowImplicitScrolling: true,
                          onPageChanged: _onPageChanged,
                          // 옆 페이지(미리 만들어 둔 것)의 START로 Tab 포커스가
                          // 가지 않게 한다. 안 보이는 버튼이 눌리는 일을 막는다.
                          // 화면 읽기는 포커스가 아니라 시맨틱을 쓰므로 그대로 넘어간다.
                          itemBuilder: (context, i) => ExcludeFocus(
                            excluding: i != page,
                            child: _GamePage(
                              key: ValueKey('home-page-${games[i].id.name}'),
                              game: games[i],
                              index: i,
                              total: games.length,
                              onStart: () => unawaited(_start(games[i])),
                              startFocus: _startFocusOf(games[i].id),
                              onMove: _goTo,
                            ),
                          ),
                        ),
                      ),
              ),
              if (games.length > 1) _PageDots(count: games.length, page: page),
            ],
          ),
        ),
      ),
    );
  }
}

/// 게임 화면을 연다.
Future<void> openGame(BuildContext context, GameInfo game, GameLaunch launch) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => game.buildPage(launch)));
}

/// 홈 START: 저장이 있으면 이어 하기, 난이도 게임이면 05 시트, 아니면 새 판.
Future<void> startGame(BuildContext context, GameInfo game) async {
  final scope = AppScope.of(context);
  scope.feedback.tap();
  final save = scope.saves.load(game.id);
  if (save != null) return openGame(context, game, ResumeGame(save));
  if (!game.hasDifficulty) return openGame(context, game, const NewGame());
  final d = await showDifficultySheet(
    context,
    game: game,
    initial: scope.records.of(game.id).last ?? Difficulty.normal,
  );
  if (d == null || !context.mounted) return;
  return openGame(context, game, NewGame(d));
}

/// 위 막대: 작은 `GAME` 로고(왼쪽)와 기록과 설정 아이콘(오른쪽).
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 24, right: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l.appTitle,
                          key: const ValueKey('home-logo'),
                          style: GameText.logoSmall,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Container(height: 2.5, color: GameColors.ink),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                key: const ValueKey('home-settings'),
                tooltip: l.settingsTitle,
                padding: EdgeInsets.zero,
                color: GameColors.ink,
                onPressed: () {
                  AppScope.of(context).feedback.tap();
                  unawaited(
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SettingsPage(),
                      ),
                    ),
                  );
                },
                icon: const GameIcon(LineIcon.settings),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 페이지 하나: 그림, 이름, 설명, 기록 요약, START, (하던 판이 있으면) 이어서 줄.
class _GamePage extends StatelessWidget {
  const _GamePage({
    super.key,
    required this.game,
    required this.index,
    required this.total,
    required this.onStart,
    required this.onMove,
    required this.startFocus,
  });

  final GameInfo game;
  final int index;
  final int total;
  final VoidCallback onStart;

  /// 화면 읽기 '다음 게임'·'이전 게임' 동작.
  final void Function(int page) onMove;

  /// START 버튼의 포커스.
  final FocusNode startFocus;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final id = game.id.name;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l.homePageSemantics(index + 1, total),
      customSemanticsActions: {
        if (index < total - 1)
          CustomSemanticsAction(label: l.homeNextGame): () => onMove(index + 1),
        if (index > 0)
          CustomSemanticsAction(label: l.homePrevGame): () => onMove(index - 1),
      },
      child: ListenableBuilder(
        listenable: Listenable.merge([scope.saves, scope.records]),
        builder: (context, _) {
          final save = scope.saves.load(game.id);
          final summary = game.homeSummary(l, scope.records.of(game.id));
          final resume = save == null
              ? null
              : [
                  l.homeResume,
                  if (game.hasDifficulty && save.difficulty != null)
                    difficultyLabel(l, save.difficulty!),
                  formatClock(save.elapsedMs),
                  if (save.progress != null) progressLabel(l, save.progress!),
                ].join(dotSeparator);
          final startLabel = save == null
              ? l.homeStartSemantics(game.name(l))
              : l.continueSemantics(
                  nameWithDifficulty(l, game, save.difficulty),
                );
          return LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth;
              final side = math.max(
                0.0,
                math.min(220.0, math.min(width - 96, box.maxHeight * 0.34)),
              );
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Figma 01 홈 v2 393×852: 그림 y172, 이름 440,
                        // START 612, 점 790. 남는 높이를 73:48:102로 나눈다.
                        // 이어서 줄은 아래 칸(102) 안에 들어가서
                        // 줄이 있든 없든 START 자리가 같다.
                        const Spacer(flex: 73),
                        Center(
                          child: HomeArt(
                            key: ValueKey('home-art-$id'),
                            id: game.id,
                            size: side,
                          ),
                        ),
                        const SizedBox(height: 48),
                        Semantics(
                          header: true,
                          child: Text(
                            game.name(l),
                            key: ValueKey('home-name-$id'),
                            style: GameText.homeName,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 13),
                        Text(
                          game.tagline(l),
                          style: GameText.homeTagline,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 12),
                        // 요약이 비어도 한 줄 자리를 남긴다(페이지마다 START 높이가 같게).
                        // 빈 자리는 화면 읽기가 빈 칸에 멈추지 않게 시맨틱에서 뺀다.
                        ExcludeSemantics(
                          excluding: summary.isEmpty,
                          child: Text(
                            summary.isEmpty ? ' ' : summary,
                            key: ValueKey('home-summary-$id'),
                            style: GameText.small.copyWith(
                              fontFeatures: GameText.tabular,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Spacer(flex: 48),
                        Center(
                          child: _StartButton(
                            key: ValueKey('home-start-$id'),
                            label: l.homeStart,
                            semanticsLabel: startLabel,
                            width: math.min(200, width - 48),
                            onPressed: onStart,
                            focusNode: startFocus,
                          ),
                        ),
                        Expanded(
                          flex: 102,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (resume != null) ...[
                                const SizedBox(height: 16),
                                Text(
                                  resume,
                                  key: ValueKey('home-resume-$id'),
                                  style: GameText.small.copyWith(
                                    fontFeatures: GameText.tabular,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// 가운데 먹색 START 알약(200×60, 모서리 30).
class _StartButton extends StatelessWidget {
  const _StartButton({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.width,
    required this.onPressed,
    required this.focusNode,
  });

  final String label;
  final String semanticsLabel;
  final double width;
  final VoidCallback onPressed;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      // 아래 InkWell의 누르기 동작이 excludeSemantics로 빠지므로 여기서 다시 준다.
      onTap: onPressed,
      child: SizedBox(
        width: math.max(0, width),
        child: Material(
          color: GameColors.ink,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            focusNode: focusNode,
            onTap: onPressed,
            splashColor: GameColors.white.withValues(alpha: 0.12),
            highlightColor: GameColors.white.withValues(alpha: 0.12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    style: GameText.homeStart,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 아래 점: 지금 페이지는 18×6 먹색, 나머지는 6×6 테두리색. 넘겨도 제자리.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.page});

  final int count;
  final int page;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _pageDuration;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Row(
          key: const ValueKey('home-dots'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              AnimatedContainer(
                key: ValueKey('home-dot-$i'),
                duration: duration,
                curve: Curves.easeOutCubic,
                width: i == page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == page ? GameColors.ink : GameColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
