import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import '../../widgets/impact.dart';
import 'sudoku_engine.dart';

/// 판 숫자·메모의 글자 모양. 칸 크기에 묶여 있어 시스템 글자 크기를 따르지 않는다.
TextStyle _digitStyle(double size, Color color) => TextStyle(
  fontFamily: GameText.family,
  fontSize: size,
  height: 1,
  fontWeight: FontWeight.w400,
  color: color,
);

/// 칸 하나의 화면 읽기 글.
String sudokuCellSemantics(AppLocalizations l, SudokuEngine e, int i) {
  final v = e.valueAt(i);
  final String content;
  if (e.isGiven(i)) {
    content = l.sudokuCellGiven(v);
  } else if (v != 0) {
    content = e.isWrong(i) ? l.sudokuCellWrong(v) : '$v';
  } else if (e.notesAt(i) != 0) {
    final notes = [
      for (var d = 1; d <= 9; d++)
        if (e.notesAt(i) & (1 << (d - 1)) != 0) d,
    ];
    content = l.sudokuCellNotes(notes.join(' '));
  } else {
    content = l.sudokuCellEmpty;
  }
  return l.sudokuCellLabel(i ~/ 9 + 1, i % 9 + 1, content);
}

/// 스도쿠 판(81칸 + 선). 한 변 [side].
class SudokuBoard extends StatelessWidget {
  const SudokuBoard({
    super.key,
    required this.engine,
    required this.side,
    required this.onTapCell,
  });

  final SudokuEngine engine;
  final double side;

  /// 칸을 눌렀을 때. null이면 누를 수 없음(끝난 판).
  final ValueChanged<int>? onTapCell;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cell = side / 9;
    final sel = engine.selected;
    final selRow = sel ~/ 9, selCol = sel % 9, selBox = boxOf(sel);
    return RepaintBoundary(
      child: Semantics(
        container: true,
        label: l.sudokuBoard,
        child: CustomPaint(
          foregroundPainter: _GridPainter(),
          child: SizedBox(
            width: side,
            height: side,
            child: Column(
              children: [
                for (var r = 0; r < 9; r++)
                  Row(
                    children: [
                      for (var c = 0; c < 9; c++)
                        _Cell(
                          key: ValueKey('sudoku-cell-${r * 9 + c}'),
                          index: r * 9 + c,
                          size: cell,
                          engine: engine,
                          background: r * 9 + c == sel
                              ? GameColors.divider
                              : (r == selRow ||
                                    c == selCol ||
                                    boxOf(r * 9 + c) == selBox)
                              ? GameColors.surface
                              : GameColors.white,
                          label: sudokuCellSemantics(l, engine, r * 9 + c),
                          onTap: onTapCell,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.index,
    required this.size,
    required this.engine,
    required this.background,
    required this.label,
    required this.onTap,
  });

  final int index;
  final double size;
  final SudokuEngine engine;
  final Color background;
  final String label;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final v = engine.valueAt(index);
    final notes = engine.notesAt(index);
    Widget? content;
    if (v != 0) {
      final color = engine.isGiven(index)
          ? GameColors.ink
          : engine.isWrong(index)
          ? GameColors.red
          : GameColors.blue;
      content = Center(
        child: PopIn(
          // 숫자가 바뀔 때마다 새로 톡 나타난다.
          key: ValueKey(v),
          animate: engine.selected == index && !engine.isGiven(index),
          child: Text(
            '$v',
            textScaler: TextScaler.noScaling,
            style: _digitStyle(size * 22 / 40, color),
          ),
        ),
      );
    } else if (notes != 0) {
      content = _Notes(notes: notes, size: size);
    }
    final tap = onTap;
    return Semantics(
      container: true,
      button: true,
      selected: engine.selected == index,
      label: label,
      onTap: tap == null ? null : () => tap(index),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap == null ? null : () => tap(index),
          child: Container(
            width: size,
            height: size,
            color: background,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// 메모: 칸을 3×3으로 나눠 1은 왼쪽 위, 5는 가운데, 9는 오른쪽 아래.
class _Notes extends StatelessWidget {
  const _Notes({required this.notes, required this.size});

  final int notes;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = _digitStyle(size * 9 / 40, GameColors.sub);
    return Padding(
      padding: EdgeInsets.all(size / 16),
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            Expanded(
              child: Row(
                children: [
                  for (var c = 0; c < 3; c++)
                    Expanded(
                      child: Center(
                        child: notes & (1 << (r * 3 + c)) != 0
                            ? Text(
                                '${r * 3 + c + 1}',
                                textScaler: TextScaler.noScaling,
                                style: style,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 판의 선: 얇은 선 0.5(border), 3칸마다 굵은 선 1.5(먹색), 바깥 테두리 1.5.
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 9;
    final thin = Paint()
      ..color = GameColors.border
      ..strokeWidth = 0.5;
    final thick = Paint()
      ..color = GameColors.ink
      ..strokeWidth = 1.5;
    for (var k = 1; k < 9; k++) {
      if (k % 3 == 0) continue;
      final p = k * cell;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), thin);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), thin);
    }
    for (final k in const [3, 6]) {
      final p = k * cell;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), thick);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), thick);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(2)),
      Paint()
        ..color = GameColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}

/// 판 아래 숫자판(1~9 한 줄). 칸 하나 폭 = 판 칸 폭.
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.cell,
    required this.isDone,
    required this.notesMode,
    required this.onDigit,
  });

  final double cell;
  final bool Function(int d) isDone;
  final bool notesMode;

  /// 숫자를 눌렀을 때. null이면 누를 수 없음(끝난 판).
  final ValueChanged<int>? onDigit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var d = 1; d <= 9; d++)
          Builder(
            builder: (context) {
              final done = isDone(d);
              final tap = onDigit;
              final action = done || tap == null ? null : () => tap(d);
              return Semantics(
                container: true,
                button: true,
                enabled: !done,
                label: notesMode ? l.sudokuNoteDigit(d) : l.sudokuEnterDigit(d),
                onTap: action,
                child: ExcludeSemantics(
                  child: InkWell(
                    key: ValueKey('sudoku-digit-$d'),
                    onTap: action,
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: cell,
                      height: 56,
                      child: Center(
                        child: Text(
                          '$d',
                          textScaler: TextScaler.noScaling,
                          style: _digitStyle(
                            cell * 28 / 40,
                            done ? GameColors.border : GameColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
