import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/difficulty.dart';
import '../core/format.dart';
import '../core/save_store.dart';
import '../games/registry.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import '../widgets/difficulty_sheet.dart';
import '../widgets/game_icons.dart';
import 'settings_page.dart';

/// 01 홈: 로고, 이어 하기 카드, 게임 목록.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: GameColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([scope.saves, scope.records]),
          builder: (context, _) {
            final games = scope.enabledGames;
            final latest = scope.saves.latest(games.map((g) => g.id));
            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 44, 24, 32),
              children: [
                const _Header(),
                const SizedBox(height: 25),
                if (latest != null) ...[
                  _ContinueCard(save: latest),
                  const SizedBox(height: 28),
                ],
                Semantics(
                  header: true,
                  child: Text(l.gamesSection, style: GameText.section),
                ),
                const SizedBox(height: 8),
                if (games.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(l.homeEmpty, style: GameText.small),
                  ),
                for (final (i, g) in games.indexed)
                  _GameRow(game: g, showDivider: i < games.length - 1),
              ],
            );
          },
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

/// 목록 줄을 눌렀을 때: 저장이 있으면 이어 하기, 난이도 게임이면 05 시트, 아니면 새 판.
Future<void> startFromList(BuildContext context, GameInfo game) async {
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

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(l.appTitle, style: GameText.logo),
                    ),
                    const SizedBox(height: 2),
                    Container(height: 3, color: GameColors.ink),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(l.tagline, style: GameText.tagline),
            ],
          ),
        ),
        // Figma: 아이콘이 오른쪽 여백 끝에 붙고 로고보다 9 아래.
        // 터치 영역 48을 지키려고 상자를 오른쪽 위로 옮긴다.
        Transform.translate(
          offset: const Offset(12, -3),
          child: SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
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
        ),
      ],
    );
  }
}

/// 먹색 이어 하기 카드.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.save});

  final SavedGame save;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final game = scope.gameOf(save.game);
    final title = nameWithDifficulty(l, game, save.difficulty);
    final progress = save.progress == null
        ? null
        : progressLabel(l, save.progress!);
    final detail = [formatClock(save.elapsedMs), ?progress].join(dotSeparator);
    void open() {
      scope.feedback.tap();
      unawaited(openGame(context, game, ResumeGame(save)));
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        label: l.continueSemantics(title),
        excludeSemantics: true,
        value: detail,
        // 아래 InkWell의 누르기 동작이 excludeSemantics로 빠지므로
        // 화면 읽기(TalkBack·VoiceOver)가 누를 수 있게 여기서 다시 준다.
        onTap: open,
        child: Material(
          color: GameColors.ink,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('continue-card'),
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.continueLabel, style: GameText.cardSmall),
                        const SizedBox(height: 6),
                        Text(title, style: GameText.cardTitle),
                        const SizedBox(height: 10),
                        Text(detail, style: GameText.cardProgress),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: GameColors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const GameIcon(LineIcon.play, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 게임 목록 한 줄(아이콘 상자 48, 이름, 설명, 오른쪽 기록 요약).
class _GameRow extends StatelessWidget {
  const _GameRow({required this.game, required this.showDivider});

  final GameInfo game;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final summary = game.homeSummary(l, scope.records.of(game.id));
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: ValueKey('game-${game.id.name}'),
          onTap: () => unawaited(startFromList(context, game)),
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: GameColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: SizedBox.square(
                        dimension: 24,
                        child: CustomPaint(painter: game.icon(GameColors.ink)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(game.name(l), style: GameText.listName),
                          const SizedBox(height: 5),
                          Text(game.tagline(l), style: GameText.small),
                        ],
                      ),
                    ),
                    if (summary.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      // 큰 점수·작은 화면·큰 글자에서도 줄이 넘치지 않게
                      // 남은 폭의 절반까지만 쓰고 넘으면 줄임표로 자른다.
                      Flexible(
                        child: Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: GameText.small.copyWith(
                            fontFeatures: GameText.tabular,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 13),
                Padding(
                  padding: const EdgeInsets.only(left: 64),
                  child: Container(
                    height: 1,
                    color: showDivider
                        ? GameColors.divider
                        : GameColors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
