import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';

/// 게임 화면 아래 도구 버튼(아이콘 + 작은 글자).
/// 켜진 상태면 옅은 바탕(surface) + 먹색 글자(Figma 10 '메모 켜기').
class ToolButton extends StatelessWidget {
  const ToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
    this.toggled,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;

  /// 켜짐(예: 메모 켜기).
  final bool active;

  /// 켜고 끄는 도구면 지금 상태. 주면 꺼짐(false)도 화면 읽기에 알린다.
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      // 눌 수 없는 도구는 화면 읽기에 '사용할 수 없음'으로 알린다.
      enabled: onPressed != null,
      toggled: toggled ?? (active ? true : null),
      child: Material(
        color: active ? GameColors.surface : GameColors.transparent,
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
                          : (active ? GameColors.ink : GameColors.sub),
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
