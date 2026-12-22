import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';

/// 게임 화면 아래 도구 버튼(아이콘 + 작은 글자). 켜진 상태면 회색 바탕.
class ToolButton extends StatelessWidget {
  const ToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;

  /// 켜짐(예: 메모 켜기).
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: active ? true : null,
      child: Material(
        color: active ? GameColors.surface2 : GameColors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56, minHeight: 62),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      height: 14 / 11,
                      color: onPressed == null
                          ? GameColors.border
                          : GameColors.sub,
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
