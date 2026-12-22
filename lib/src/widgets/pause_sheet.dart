import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/game_text.dart';
import 'pill_button.dart';
import 'sheet_frame.dart';

/// 04 멈춤 시트에서 고른 것.
enum PauseAction { resume, newGame, backToHome }

/// 04 멈춤 시트. 바깥을 누르거나 뒤로 가면 [PauseAction.resume].
Future<PauseAction> showPauseSheet(BuildContext context) async {
  final action = await showGameSheet<PauseAction>(
    context,
    builder: (context) => const PauseSheet(),
  );
  return action ?? PauseAction.resume;
}

class PauseSheet extends StatelessWidget {
  const PauseSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void choose(PauseAction a) => Navigator.of(context).pop(a);
    return SheetFrame(
      children: [
        Semantics(
          header: true,
          child: Text(l.pausedTitle, style: GameText.sheetTitle),
        ),
        const SizedBox(height: 10),
        Text(l.pausedBody, style: GameText.sheetBody),
        const SizedBox(height: 37),
        PillButton(
          label: l.resume,
          onPressed: () => choose(PauseAction.resume),
        ),
        const SizedBox(height: 12),
        PillButton(
          label: l.newGame,
          style: PillStyle.outlined,
          onPressed: () => choose(PauseAction.newGame),
        ),
        const SizedBox(height: 8),
        PillButton(
          label: l.backToHome,
          style: PillStyle.text,
          onPressed: () => choose(PauseAction.backToHome),
        ),
      ],
    );
  }
}
