import 'package:material_ui/material_ui.dart';

import 'game_colors.dart';
import 'game_text.dart';

/// 앱 전체 테마. 밝은 테마 하나만 있다(다크 모드 없음).
ThemeData buildGameTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: GameColors.ink,
        brightness: Brightness.light,
      ).copyWith(
        primary: GameColors.ink,
        onPrimary: GameColors.white,
        secondary: GameColors.ink,
        onSecondary: GameColors.white,
        surface: GameColors.white,
        onSurface: GameColors.ink,
        error: GameColors.red,
        outline: GameColors.border,
        outlineVariant: GameColors.divider,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: GameText.family,
    scaffoldBackgroundColor: GameColors.background,
    canvasColor: GameColors.background,
    dividerColor: GameColors.divider,
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme().apply(
      bodyColor: GameColors.ink,
      displayColor: GameColors.ink,
    ),
    iconTheme: const IconThemeData(color: GameColors.ink, size: 24),
    dialogTheme: const DialogThemeData(
      backgroundColor: GameColors.white,
      surfaceTintColor: GameColors.white,
      barrierColor: GameColors.scrim,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: GameColors.white,
      surfaceTintColor: GameColors.white,
      modalBarrierColor: GameColors.scrim,
    ),
    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
        color: GameColors.ink,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      textStyle: TextStyle(color: GameColors.white, fontSize: 13),
    ),
  );
}
