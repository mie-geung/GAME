import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/difficulty.dart';
import '../games/registry.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import 'pill_button.dart';
import 'sheet_frame.dart';

/// 05 새 게임 난이도 시트. 고르지 않고 닫으면 null.
/// [initial]이 미리 선택된다(그 게임에 없는 난이도면 보통 또는 첫 난이도).
Future<Difficulty?> showDifficultySheet(
  BuildContext context, {
  required GameInfo game,
  Difficulty? initial,
}) {
  return showGameSheet<Difficulty>(
    context,
    builder: (context) => DifficultySheet(game: game, initial: initial),
  );
}

class DifficultySheet extends StatefulWidget {
  const DifficultySheet({super.key, required this.game, this.initial});

  final GameInfo game;
  final Difficulty? initial;

  @override
  State<DifficultySheet> createState() => _DifficultySheetState();
}

class _DifficultySheetState extends State<DifficultySheet> {
  late Difficulty _selected = _initial();

  Difficulty _initial() {
    final options = widget.game.difficulties;
    final want = widget.initial ?? Difficulty.normal;
    if (options.contains(want)) return want;
    if (options.contains(Difficulty.normal)) return Difficulty.normal;
    return options.isEmpty ? Difficulty.normal : options.first;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SheetFrame(
      children: [
        Semantics(
          header: true,
          child: Text(widget.game.name(l), style: GameText.sheetTitle),
        ),
        const SizedBox(height: 8),
        Text(l.chooseDifficulty, style: GameText.sheetBody),
        const SizedBox(height: 19),
        for (final (i, d) in widget.game.difficulties.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          _DifficultyOption(
            label: difficultyLabel(l, d),
            hint: widget.game.difficultyHint(l, d),
            selected: d == _selected,
            onTap: () => setState(() => _selected = d),
          ),
        ],
        const SizedBox(height: 20),
        PillButton(
          label: l.start,
          onPressed: () => Navigator.of(context).pop(_selected),
        ),
      ],
    );
  }
}

/// 난이도 한 줄(높이 52). 선택되면 옅은 바탕 + 먹색 굵은 테두리.
class _DifficultyOption extends StatelessWidget {
  const _DifficultyOption({
    required this.label,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: selected
          ? const BorderSide(color: GameColors.ink, width: 1.5)
          : const BorderSide(color: GameColors.divider),
    );
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? GameColors.surface : GameColors.white,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: AppScope.withTap(context, onTap),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(label, style: GameText.option),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      hint,
                      style: GameText.small,
                      textAlign: TextAlign.end,
                    ),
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
