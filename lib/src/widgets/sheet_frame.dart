import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';

/// 아래에서 올라오는 시트를 띄운다(03·04·05 공통).
Future<T?> showGameSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    barrierColor: GameColors.scrim,
    backgroundColor: GameColors.white,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: builder,
  );
}

/// 시트 안의 틀: 위 손잡이, 좌우 여백 24, 아래 안전 영역.
/// 글자가 커져도 넘치지 않게 스크롤된다.
class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bottom = math.max(MediaQuery.viewPaddingOf(context).bottom, 16.0);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 8, 24, bottom + 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: GameColors.border,
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
          ),
          const SizedBox(height: 23),
          ...children,
        ],
      ),
    );
  }
}
