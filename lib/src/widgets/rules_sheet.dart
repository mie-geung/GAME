import 'package:material_ui/material_ui.dart';

import '../games/registry.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import 'pill_button.dart';
import 'sheet_frame.dart';

/// 03 규칙 보기 시트.
Future<void> showRulesSheet(
  BuildContext context,
  GameInfo game, {
  List<String>? rules,
}) {
  return showGameSheet<void>(
    context,
    builder: (context) => RulesSheet(game: game, rules: rules),
  );
}

class RulesSheet extends StatelessWidget {
  const RulesSheet({super.key, required this.game, this.rules});

  final GameInfo game;

  /// 게임 규칙 대신 보일 줄(스테이지마다 다른 마지막 게임).
  final List<String>? rules;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rules = this.rules ?? game.rules(l);
    return SheetFrame(
      children: [
        Semantics(
          header: true,
          child: Text(l.rulesTitle(game.name(l)), style: GameText.sheetTitle),
        ),
        const SizedBox(height: 22),
        for (final (i, rule) in rules.indexed) ...[
          if (i > 0) const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 2, top: 6, right: 12),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: GameColors.ink,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(child: Text(rule, style: GameText.rule)),
            ],
          ),
        ],
        const SizedBox(height: 40),
        PillButton(
          label: l.rulesOk,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
