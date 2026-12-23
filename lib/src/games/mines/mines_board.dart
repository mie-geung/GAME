import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../widgets/game_icons.dart';
import '../../widgets/impact.dart';
import 'mines_engine.dart';

/// 판 한 변([side])과 칸 수([n])로 칸 크기·간격을 정한다(Figma 12: 393 폭 쉬움 38/2.4).
({double cell, double gap}) minesGeometry(double side, int n) {
  final gap = (side * 2.4 / 361.2).clamp(1.0, 2.4);
  final cell = max(0.0, (side - (n - 1) * gap) / n);
  return (cell: cell, gap: gap);
}

/// 길게 누르기로 보는 시간.
const Duration minesLongPress = Duration(milliseconds: 400);

/// 지뢰 판(Figma 12). 칸 하나하나는 위젯이고(화면 읽기용),
/// 탭·길게 누르기는 판 전체의 제스처 하나가 받는다.
class MinesBoard extends StatelessWidget {
  const MinesBoard({
    super.key,
    required this.engine,
    required this.side,
    required this.onTap,
    required this.onLongPress,
    this.touched = 0,
  });

  final MinesEngine engine;
  final double side;

  /// 마지막으로 누른 칸. 여기서부터 차례로 열린다(그림만).
  final int touched;

  /// 칸 탭(끝난 판이면 null).
  final void Function(int index)? onTap;

  /// 칸 길게 누르기(끝난 판이면 null).
  final void Function(int index)? onLongPress;

  int _indexAt(Offset p, double cell, double gap) {
    final pitch = cell + gap;
    int axis(double v, int n) =>
        ((v - cell / 2) / pitch).round().clamp(0, n - 1);
    return axis(p.dy, engine.rows) * engine.cols + axis(p.dx, engine.cols);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final geo = minesGeometry(side, engine.cols);
    final cell = geo.cell, gap = geo.gap;
    final tap = onTap, long = onLongPress;
    return Semantics(
      container: true,
      label: l.minesBoard,
      child: RawGestureDetector(
        key: const ValueKey('mines-board'),
        behavior: HitTestBehavior.opaque,
        gestures: {
          if (tap != null)
            TapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  TapGestureRecognizer.new,
                  (r) =>
                      r.onTapUp = (d) =>
                          tap(_indexAt(d.localPosition, cell, gap)),
                ),
          if (long != null)
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer
                >(
                  () => LongPressGestureRecognizer(duration: minesLongPress),
                  (r) =>
                      r.onLongPressStart = (d) =>
                          long(_indexAt(d.localPosition, cell, gap)),
                ),
        },
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: side,
            child: MediaQuery.withNoTextScaling(
              child: Stack(
                children: [
                  for (var i = 0; i < engine.cellCount; i++)
                    Positioned(
                      left: (i % engine.cols) * (cell + gap),
                      top: (i ~/ engine.cols) * (cell + gap),
                      width: cell,
                      height: cell,
                      child: MinesCell(
                        key: ValueKey('mines-cell-$i'),
                        engine: engine,
                        index: i,
                        size: cell,
                        label: _label(l, i),
                        onTap: tap == null || !_tapDoesSomething(i)
                            ? null
                            : () => tap(i),
                        onLongPress: long == null || !_longDoesSomething(i)
                            ? null
                            : () => long(i),
                        longPressHint: engine.flagMode
                            ? l.minesModeOpen
                            : l.minesModeFlag,
                      ),
                    ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: MinesReveal(
                        engine: engine,
                        from: touched,
                        cell: cell,
                        gap: gap,
                      ),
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

  // 화면 읽기 동작은 실제로 무언가 할 때만 보인다(MinesPage.tapCell·
  // longPressCell과 같은 조건). 아무 일도 안 하는 동작을 알려 주지 않는다.

  /// 탭: 열기 모드에서 깃발 칸만 아무 일도 안 한다.
  bool _tapDoesSomething(int i) =>
      engine.isOpen(i) || engine.flagMode || !engine.isFlagged(i);

  /// 길게 누르기: 열린 칸, 그리고 깃발 모드의 깃발 칸은 아무 일도 안 한다.
  bool _longDoesSomething(int i) =>
      !engine.isOpen(i) && !(engine.flagMode && engine.isFlagged(i));

  String _label(AppLocalizations l, int i) {
    final e = engine;
    final String content;
    if (e.isExploded(i)) {
      content = l.minesCellExploded;
    } else if (e.isWrongFlag(i)) {
      content = l.minesCellWrongFlag;
    } else if (e.isFlagged(i)) {
      content = l.minesCellFlagged;
    } else if (e.isOpen(i)) {
      final n = e.adjacent(i);
      content = n == 0 ? l.minesCellEmpty : l.minesCellNumber(n);
    } else if (e.isOver && e.isMine(i)) {
      content = l.minesCellMine;
    } else {
      content = l.minesCellClosed;
    }
    return l.minesCellLabel(i ~/ e.cols + 1, i % e.cols + 1, content);
  }
}

/// 칸 하나.
class MinesCell extends StatelessWidget {
  const MinesCell({
    super.key,
    required this.engine,
    required this.index,
    required this.size,
    required this.label,
    required this.onTap,
    required this.onLongPress,
    required this.longPressHint,
  });

  final MinesEngine engine;
  final int index;
  final double size;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String longPressHint;

  @override
  Widget build(BuildContext context) {
    final e = engine;
    final i = index;
    final radius = BorderRadius.circular(max(3.0, size * 6 / 38));
    Color bg = GameColors.surface2;
    BoxBorder? border;
    Widget? child;
    if (e.isExploded(i)) {
      bg = GameColors.red;
      child = const CustomPaint(painter: MinePainter(color: GameColors.white));
    } else if (e.isFlagged(i)) {
      child = Center(
        child: PopIn(
          from: 0.4,
          animate: !e.isOver,
          child: SizedBox.square(
            dimension: size * 22 / 38,
            child: CustomPaint(
              painter: const FlagPainter(),
              foregroundPainter: e.isWrongFlag(i)
                  ? const _CrossPainter()
                  : null,
            ),
          ),
        ),
      );
    } else if (e.isOpen(i)) {
      bg = GameColors.white;
      border = Border.all(color: GameColors.divider);
      final n = e.adjacent(i);
      if (n > 0) {
        child = Center(
          child: Text(
            '$n',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: size * 18 / 38,
              fontWeight: FontWeight.w600,
              height: 1,
              color: GameColors.ink,
            ),
          ),
        );
      }
    } else if (e.isOver && e.isMine(i)) {
      child = const CustomPaint(painter: MinePainter());
    }
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      onLongPress: onLongPress,
      onLongPressHint: onLongPress == null ? null : longPressHint,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          border: border,
          borderRadius: radius,
        ),
        child: child == null ? null : SizedBox.expand(child: child),
      ),
    );
  }
}

/// 여러 칸이 한꺼번에 열릴 때, 누른 칸에서부터 물결처럼 열리는 그림.
/// 칸은 이미 열렸고, 그 위에 덮개만 잠깐 그렸다가 차례로 줄인다.
class MinesReveal extends StatefulWidget {
  const MinesReveal({
    super.key,
    required this.engine,
    required this.from,
    required this.cell,
    required this.gap,
  });

  final MinesEngine engine;
  final int from;
  final double cell, gap;

  @override
  State<MinesReveal> createState() => _MinesRevealState();
}

class _MinesRevealState extends State<MinesReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  // 첫 탭 전의 판을 기억해야 첫 물결이 보인다(늦게 읽으면 이미 열린 판이다).
  late List<bool> _open;
  List<int> _fresh = const [];

  @override
  void initState() {
    super.initState();
    _open = _look();
  }

  List<bool> _look() => [
    for (var i = 0; i < widget.engine.cellCount; i++) widget.engine.isOpen(i),
  ];

  @override
  void didUpdateWidget(MinesReveal old) {
    super.didUpdateWidget(old);
    final now = _look();
    final same = identical(old.engine, widget.engine);
    final fresh = [
      if (same)
        for (var i = 0; i < now.length; i++)
          if (now[i] && !_open[i]) i,
    ];
    _open = now;
    if (!same) {
      _fresh = const [];
      _t.value = 1;
    } else if (fresh.isNotEmpty && !MediaQuery.disableAnimationsOf(context)) {
      _fresh = fresh;
      _t.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RevealPainter(
      _t,
      _fresh,
      widget.from,
      widget.engine.cols,
      widget.cell,
      widget.gap,
    ),
  );
}

class _RevealPainter extends CustomPainter {
  _RevealPainter(this.t, this.cells, this.from, this.cols, this.cell, this.gap)
    : super(repaint: t);

  final Animation<double> t;
  final List<int> cells;
  final int from, cols;
  final double cell, gap;

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value >= 1) return;
    final paint = Paint()..color = GameColors.surface2;
    final radius = Radius.circular(max(3.0, cell * 6 / 38));
    for (final i in cells) {
      final dx = (i % cols - from % cols).abs();
      final dy = (i ~/ cols - from ~/ cols).abs();
      final wait = min(0.6, sqrt(dx * dx + dy * dy) * 0.07);
      final k = 1 - ((t.value - wait) / 0.4).clamp(0.0, 1.0);
      if (k <= 0) continue;
      final center = Offset(
        (i % cols) * (cell + gap) + cell / 2,
        (i ~/ cols) * (cell + gap) + cell / 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: cell * k, height: cell * k),
          radius,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RevealPainter old) =>
      old.cells != cells || old.cell != cell || old.gap != gap;
}

/// 틀린 깃발 위의 × 표시.
class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = GameColors.ink
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(size.width, size.height), p);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), p);
  }

  @override
  bool shouldRepaint(_CrossPainter oldDelegate) => false;
}

/// 열기/깃발 모드 토글(Figma 12: 200×44 알약).
class MinesModeToggle extends StatelessWidget {
  const MinesModeToggle({
    super.key,
    required this.flagMode,
    required this.onChanged,
  });

  final bool flagMode;
  final ValueChanged<bool>? onChanged;

  /// 글자 크기에 따른 높이.
  static double heightFor(TextScaler scaler) => max(44, scaler.scale(17) + 27);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final h = heightFor(MediaQuery.textScalerOf(context));
    Widget half(String label, bool selected, bool value) => Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onChanged == null ? null : () => onChanged!(value),
      child: GestureDetector(
        key: ValueKey('mines-mode-${value ? 'flag' : 'open'}'),
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(value),
        child: Container(
          width: 96,
          height: h - 8,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? GameColors.ink : GameColors.transparent,
            borderRadius: BorderRadius.circular((h - 8) / 2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? GameColors.white : GameColors.sub,
              ),
            ),
          ),
        ),
      ),
    );
    return Container(
      width: 200,
      height: h,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: GameColors.surface,
        borderRadius: BorderRadius.circular(h / 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          half(l.minesModeOpen, !flagMode, false),
          half(l.minesModeFlag, flagMode, true),
        ],
      ),
    );
  }
}
