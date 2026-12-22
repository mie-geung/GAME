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
///
/// 선택 매개변수(Figma 16 블록 내리기 끝):
/// - [subtitle]: 주면 "게임 이름 · 난이도" 대신 이 글("점수").
/// - [detail]: 큰 숫자 아래 한 줄. 기록을 넣은 뒤 그 결과로 만든다.
/// - [newGameLabel]: 먹색 버튼 글자("다시 하기"). 없으면 "새 게임".
/// - [showNewBest]: false면 기록이 좋아져도 '최고 기록' 알약을 숨긴다(오목).
///   기록은 그대로 넣는다.
Future<ResultChoice> finishGame(
  BuildContext context, {
  required GameResult result,
  required String title,
  required String headline,
  GameClock? clock,
  String? subtitle,
  String Function(RecordUpdate update)? detail,
  String? newGameLabel,
  bool showNewBest = true,
}) async {
  clock?.stop();
  final scope = AppScope.of(context);
  final game = scope.gameOf(result.game);
  final sub =
      subtitle ??
      nameWithDifficulty(AppLocalizations.of(context), game, result.difficulty);
  final update = await scope.records.submit(
    result,
    perDifficulty: game.recordsPerDifficulty,
  );
  await scope.saves.delete(result.game);
  final detailText = detail?.call(update);
  while (true) {
    if (!context.mounted) break;
    final action = await showResultDialog(
      context,
      title: title,
      subtitle: sub,
      headline: headline,
      isNewBest: showNewBest && update.isNewBest,
      detail: detailText,
      newGameLabel: newGameLabel,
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

/// 06 결과 카드. 바깥을 눌러도 닫히지 않고, 시스템 뒤로는 '처음으로'.
Future<ResultAction> showResultDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String headline,
  required bool isNewBest,
  String? detail,
  String? newGameLabel,
  String? homeLabel,
  ResultAction backAction = ResultAction.home,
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
      detail: detail,
      newGameLabel: newGameLabel,
      homeLabel: homeLabel,
      backAction: backAction,
    ),
  );
  return action ?? backAction;
}

class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.headline,
    required this.isNewBest,
    this.detail,
    this.newGameLabel,
    this.homeLabel,
    this.backAction = ResultAction.home,
  });

  final String title;
  final String subtitle;
  final String headline;
  final bool isNewBest;

  /// 큰 숫자 아래 작은 한 줄(없으면 안 보임).
  final String? detail;

  /// 먹색 버튼 글자(없으면 "새 게임").
  final String? newGameLabel;

  /// 아래 글자 버튼 글자(없으면 "처음으로").
  final String? homeLabel;

  /// 시스템 뒤로가 돌려줄 값(기본 처음으로).
  final ResultAction backAction;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopScope<ResultAction>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(backAction);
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
              if (detail != null) ...[
                const SizedBox(height: 4),
                Text(
                  detail!,
                  style: GameText.small,
                  textAlign: TextAlign.center,
                ),
              ],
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
                label: newGameLabel ?? l.newGame,
                onPressed: () =>
                    Navigator.of(context).pop(ResultAction.newGame),
              ),
              const SizedBox(height: 4),
              PillButton(
                label: homeLabel ?? l.backToHome,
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
