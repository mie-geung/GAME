import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/difficulty.dart';
import '../core/game_clock.dart';
import '../core/records.dart';
import '../games/registry.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import 'difficulty_sheet.dart';
import 'pill_button.dart';

/// 결과 카드에서 고른 것.
enum ResultAction { newGame, home }

/// [finishGame]의 결과. 새 게임이면 고른 난이도(난이도 없는 게임은 null).
typedef ResultChoice = ({ResultAction action, Difficulty? difficulty});

/// 판이 끝났을 때 모든 게임이 부르는 한 함수.
///
/// 순서: 시계 멈춤 → 기록 넣기 → 저장 지우기 → 06 결과 카드.
/// 부르기 전에 페이지는 `isOver = true`로 바꿔 이후 자동 저장을 막는다.
/// '새 게임'은 난이도 게임이면 05 시트를 거친다(닫으면 결과 카드로 돌아감).
/// 돌려받은 뒤 `home`이면 페이지가 스스로 닫고, `newGame`이면 새 판을 연다.
Future<ResultChoice> finishGame(
  BuildContext context, {
  required GameResult result,
  required String title,
  required String headline,
  GameClock? clock,
}) async {
  clock?.stop();
  final scope = AppScope.of(context);
  final game = scope.gameOf(result.game);
  final subtitle = nameWithDifficulty(
    AppLocalizations.of(context),
    game,
    result.difficulty,
  );
  final update = await scope.records.submit(
    result,
    perDifficulty: game.recordsPerDifficulty,
  );
  await scope.saves.delete(result.game);
  while (true) {
    if (!context.mounted) break;
    final action = await showResultDialog(
      context,
      title: title,
      subtitle: subtitle,
      headline: headline,
      isNewBest: update.isNewBest,
    );
    if (action == ResultAction.home) break;
    if (!game.hasDifficulty) {
      return (action: ResultAction.newGame, difficulty: null);
    }
    if (!context.mounted) break;
    final d = await showDifficultySheet(
      context,
      game: game,
      initial: result.difficulty,
    );
    if (d != null) return (action: ResultAction.newGame, difficulty: d);
  }
  return (action: ResultAction.home, difficulty: null);
}

/// 06 결과 카드. 바깥을 눌러도 닫히지 않고, 시스템 뒤로는 '목록으로'.
Future<ResultAction> showResultDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String headline,
  required bool isNewBest,
}) async {
  final action = await showDialog<ResultAction>(
    context: context,
    barrierDismissible: false,
    barrierColor: GameColors.scrim,
    builder: (context) => ResultCard(
      title: title,
      subtitle: subtitle,
      headline: headline,
      isNewBest: isNewBest,
    ),
  );
  return action ?? ResultAction.home;
}

class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.headline,
    required this.isNewBest,
  });

  final String title;
  final String subtitle;
  final String headline;
  final bool isNewBest;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopScope<ResultAction>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(ResultAction.home);
      },
      child: Dialog(
        backgroundColor: GameColors.white,
        surfaceTintColor: GameColors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: GameText.resultTitle,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                style: GameText.resultSub,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 21),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(headline, style: GameText.resultNumber),
              ),
              if (isNewBest) ...[
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 96),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: GameColors.surface2,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      l.newBest,
                      style: GameText.badge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              PillButton(
                label: l.newGame,
                onPressed: () =>
                    Navigator.of(context).pop(ResultAction.newGame),
              ),
              const SizedBox(height: 4),
              PillButton(
                label: l.backToList,
                style: PillStyle.text,
                onPressed: () => Navigator.of(context).pop(ResultAction.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
