import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import '../../widgets/game_icons.dart';
import 'blocks_engine.dart';
import 'blocks_motion.dart';
import 'blocks_pieces.dart';

/// 판을 다시 그리라고 알리는 신호(매 프레임 setState 대신).
class BoardRepaint extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Figma 11 기준 칸 크기(393 폭).
const double figmaCell = 30;

/// 판 그림. 쌓인 칸은 옅은 회색, 지금 조각은 먹색. 줄 선은 없다.
/// 엔진 상태는 그릴 때 직접 읽고, [repaint]가 알릴 때만 다시 그린다.
class BlocksBoardPainter extends CustomPainter {
  BlocksBoardPainter({
    required this.engine,
    required this.cell,
    required this.motion,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final BlocksEngine engine;
  final double cell;
  final BlocksMotion motion;

  static final Paint _landed = Paint()..color = GameColors.blockLanded;
  static final Paint _piece = Paint()..color = GameColors.ink;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = cell * 2 / figmaCell;
    final radius = Radius.circular(cell * 3 / figmaCell);
    void block(double x, double y, Paint paint, [double scale = 1]) {
      final side = (cell - inset * 2) * scale;
      if (side <= 0) return;
      final rect = Rect.fromCenter(
        center: Offset((x + 0.5) * cell, (y + 0.5) * cell),
        width: side,
        height: side,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), paint);
    }

    final m = motion;
    // 떨어뜨린 길: 옅은 줄기가 남았다 사라진다.
    final streak = m.streak;
    if (streak > 0) {
      for (final (x, top, bottom) in m.path) {
        final r = Rect.fromLTRB(
          x * cell + inset,
          top * cell,
          (x + 1) * cell - inset,
          bottom * cell,
        );
        canvas.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                GameColors.gray(120, 0),
                GameColors.gray(120, 0.3 * streak),
              ],
            ).createShader(r),
        );
      }
    }
    for (var y = 0; y < BlocksEngine.rows; y++) {
      final lift = m.liftOf(y);
      for (var x = 0; x < BlocksEngine.cols; x++) {
        if (!engine.isFilled(x, y)) continue;
        // 막 놓인 칸은 먹색에서 회색으로 식는다.
        final warm = m.warmth(x, y);
        block(
          x.toDouble(),
          y - lift,
          warm > 0
              ? (Paint()
                  ..color = Color.lerp(
                    GameColors.blockLanded,
                    GameColors.ink,
                    warm,
                  )!)
              : _landed,
        );
      }
    }
    // 지워지는 줄: 가운데부터 바깥으로 작아진다.
    for (final y in m.rows) {
      for (var x = 0; x < BlocksEngine.cols; x++) {
        block(x.toDouble(), y.toDouble(), _piece, m.clearingScale(x));
      }
    }
    // 끝난 판의 새 조각은 나올 자리가 막혀 그리지 않는다.
    if (engine.isOver) return;
    final cells = engine.pieceCells.toList();
    canvas
      ..save()
      ..translate(m.dx * cell, m.dy * cell);
    if (m.turn != 0) {
      final xs = cells.map((c) => c.$1), ys = cells.map((c) => c.$2);
      final cx = (xs.reduce(min) + xs.reduce(max) + 1) / 2 * cell;
      final cy = (ys.reduce(min) + ys.reduce(max) + 1) / 2 * cell;
      canvas
        ..translate(cx, cy)
        ..rotate(m.turn)
        ..translate(-cx, -cy);
    }
    for (final (x, y) in cells) {
      block(x.toDouble(), y.toDouble(), _piece);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BlocksBoardPainter oldDelegate) =>
      oldDelegate.engine != engine ||
      oldDelegate.cell != cell ||
      oldDelegate.motion != motion;
}

/// '다음' 상자 안 조각 그림(가운데 정렬).
class _PiecePainter extends CustomPainter {
  const _PiecePainter(this.kind, this.cell, this.color);

  final PieceKind kind;
  final double cell;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cells = pieceCellsOf(kind, 0);
    var minX = 99, minY = 99, maxX = -1, maxY = -1;
    for (final (x, y) in cells) {
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }
    final gap = cell * 2 / 15;
    final w = (maxX - minX + 1) * (cell + gap) - gap;
    final h = (maxY - minY + 1) * (cell + gap) - gap;
    final left = (size.width - w) / 2;
    final top = (size.height - h) / 2;
    final paint = Paint()..color = color;
    final radius = Radius.circular(cell * 2 / 15);
    for (final (x, y) in cells) {
      final rect = Rect.fromLTWH(
        left + (x - minX) * (cell + gap),
        top + (y - minY) * (cell + gap),
        cell,
        cell,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), paint);
    }
  }

  @override
  bool shouldRepaint(_PiecePainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.cell != cell ||
      oldDelegate.color != color;
}

/// 다음 조각 상자 하나.
class NextPreview extends StatelessWidget {
  const NextPreview({
    super.key,
    required this.kind,
    required this.width,
    required this.height,
    required this.cell,
    required this.color,
  });

  final PieceKind kind;
  final double width, height, cell;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: GameColors.surface,
      borderRadius: BorderRadius.circular(8),
    ),
    child: CustomPaint(painter: _PiecePainter(kind, cell, color)),
  );
}

/// 판 오른쪽 옆 칸: 다음 2개, 점수·줄·단계.
class BlocksSidePanel extends StatelessWidget {
  const BlocksSidePanel({
    super.key,
    required this.next,
    required this.scale,
    required this.nextLabel,
    required this.stats,
  });

  /// 다음 조각 2개.
  final List<PieceKind> next;

  /// Figma 크기에 대한 비율(1 = 393 폭).
  final double scale;
  final String nextLabel;

  /// (이름, 값) 세 쌍: 점수·줄·단계.
  final List<(String, String)> stats;

  static const double width = 75;

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(
              nextLabel,
              style: _label,
              maxLines: 1,
              overflow: TextOverflow.clip,
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            container: true,
            label: nextLabel,
            child: Column(
              children: [
                NextPreview(
                  kind: next[0],
                  width: width * s,
                  height: 75 * s,
                  cell: 15 * s,
                  color: GameColors.ink,
                ),
                const SizedBox(height: 6),
                NextPreview(
                  kind: next[1],
                  width: width * s,
                  height: 60 * s,
                  cell: 14 * s,
                  color: GameColors.sub,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, (name, value)) in stats.indexed) ...[
                    if (i > 0) const SizedBox(height: 17),
                    Semantics(
                      container: true,
                      label: '$name, $value',
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: _label),
                            const SizedBox(height: 4),
                            Text(value, style: _value),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _label = TextStyle(
    fontFamily: GameText.family,
    fontSize: 12,
    height: 15 / 12,
    color: GameColors.sub,
  );

  static const _value = TextStyle(
    fontFamily: GameText.family,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 24 / 20,
    color: GameColors.ink,
    fontFeatures: GameText.tabular,
  );
}

/// 아래 버튼 다섯 개의 동작.
enum BlocksAction { left, rotate, right, softDrop, hardDrop }

/// 누르고 있으면 반복하는 동작.
bool repeats(BlocksAction a) =>
    a == BlocksAction.left ||
    a == BlocksAction.right ||
    a == BlocksAction.softDrop;

/// 아래 버튼 줄(왼쪽·돌리기·오른쪽·내리기·떨어뜨리기).
class BlocksControls extends StatelessWidget {
  const BlocksControls({
    super.key,
    required this.diameter,
    required this.labels,
    required this.onDown,
    required this.onUp,
    required this.onTap,
    required this.enabled,
  });

  final double diameter;

  /// [BlocksAction.values] 순서의 글자.
  final List<String> labels;

  /// 누르는 순간(한 번 실행 + 반복 시작).
  final void Function(BlocksAction a) onDown;

  /// 뗌(반복 멈춤).
  final void Function(BlocksAction a) onUp;

  /// 화면 읽기의 두 번 탭(한 번 실행).
  final void Function(BlocksAction a) onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final a in BlocksAction.values)
        _ControlButton(
          key: ValueKey('blocks-${a.name}'),
          action: a,
          diameter: diameter,
          label: labels[a.index],
          enabled: enabled,
          onDown: onDown,
          onUp: onUp,
          onTap: onTap,
        ),
    ],
  );
}

class _ControlButton extends StatefulWidget {
  const _ControlButton({
    super.key,
    required this.action,
    required this.diameter,
    required this.label,
    required this.enabled,
    required this.onDown,
    required this.onUp,
    required this.onTap,
  });

  final BlocksAction action;
  final double diameter;
  final String label;
  final bool enabled;
  final void Function(BlocksAction a) onDown;
  final void Function(BlocksAction a) onUp;
  final void Function(BlocksAction a) onTap;

  @override
  State<_ControlButton> createState() => _ControlButtonState();
}

class _ControlButtonState extends State<_ControlButton> {
  /// 지금 누르고 있는 손가락 수.
  final Set<int> _pointers = {};

  void _down(PointerDownEvent e) {
    if (!widget.enabled) return;
    final first = _pointers.isEmpty;
    setState(() => _pointers.add(e.pointer));
    if (first) widget.onDown(widget.action);
  }

  void _up(PointerEvent e) {
    if (!_pointers.remove(e.pointer)) return;
    setState(() {});
    if (_pointers.isEmpty) widget.onUp(widget.action);
  }

  @override
  void didUpdateWidget(_ControlButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 멈춤·끝으로 버튼이 꺼지면 누름 표시를 지운다.
    if (!widget.enabled && _pointers.isNotEmpty) _pointers.clear();
  }

  Widget _icon() {
    const size = 26.0;
    return switch (widget.action) {
      BlocksAction.left => const Icon(
        Icons.chevron_left,
        size: size,
        color: GameColors.ink,
      ),
      BlocksAction.rotate => const Icon(
        Icons.refresh,
        size: size,
        color: GameColors.ink,
      ),
      BlocksAction.right => const Icon(
        Icons.chevron_right,
        size: size,
        color: GameColors.ink,
      ),
      BlocksAction.softDrop => const Icon(
        Icons.expand_more,
        size: size,
        color: GameColors.ink,
      ),
      BlocksAction.hardDrop => const GameIcon(LineIcon.drop, size: size),
    };
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.diameter;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      onTap: widget.enabled ? () => widget.onTap(widget.action) : null,
      child: ExcludeSemantics(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerUp: _up,
          onPointerCancel: _up,
          child: SizedBox(
            width: d,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: _pointers.isEmpty ? 1 : 0.92,
                  duration: const Duration(milliseconds: 70),
                  child: Container(
                    width: d,
                    height: d,
                    decoration: BoxDecoration(
                      color: _pointers.isEmpty
                          ? GameColors.surface
                          : GameColors.divider,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: _icon(),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: d,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.label,
                      style: const TextStyle(
                        fontFamily: GameText.family,
                        fontSize: 11,
                        height: 14 / 11,
                        color: GameColors.sub,
                      ),
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
