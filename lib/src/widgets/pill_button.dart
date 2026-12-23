import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';

/// 알약 버튼의 모양.
enum PillStyle {
  /// 먹색 채움, 흰 글자
  filled,

  /// 흰 바탕, 회색 테두리
  outlined,

  /// 글자만(보조 색)
  text,

  /// 어두운 화면의 흰 채움, 먹색 글자
  light,

  /// 어두운 화면의 글자만
  lightText,
}

/// 높이 52의 알약 버튼(시트·결과 카드 공통).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = PillStyle.filled,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillStyle style;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (style) {
      PillStyle.filled => (GameColors.ink, GameColors.white, BorderSide.none),
      PillStyle.outlined => (
        GameColors.white,
        GameColors.ink,
        const BorderSide(color: GameColors.border),
      ),
      PillStyle.text => (
        GameColors.transparent,
        GameColors.sub,
        BorderSide.none,
      ),
      PillStyle.light => (GameColors.white, GameColors.ink, BorderSide.none),
      PillStyle.lightText => (
        GameColors.transparent,
        GameColors.nightSub,
        BorderSide.none,
      ),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: 52,
        minWidth: double.infinity,
      ),
      child: TextButton(
        onPressed: AppScope.withTap(context, onPressed),
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: StadiumBorder(side: side),
          textStyle: GameText.button.copyWith(
            fontWeight: style == PillStyle.text || style == PillStyle.lightText
                ? FontWeight.w400
                : FontWeight.w600,
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
