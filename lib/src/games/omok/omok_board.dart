import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import 'omok_engine.dart';

/// 판 한 변 길이(Figma 15: 393 → 361, 375 → 360, 320 → 312).
/// 폭 [width]와 판이 쓸 수 있는 높이 [height]에서 정한다.
double omokBoardSide(double width, double height) =>
    max(0.0, min(max(width - 32, min(360.0, width - 8)), height));

/// 줄 간격(판 한 변 / 15).
double omokPitch(double side) => side / OmokEngine.size;

/// 첫 줄이 판 안쪽으로 들어간 거리(Figma: 간격 24에서 11.5).
double omokInset(double side) => omokPitch(side) * 11.5 / 24;

/// 줄 간격이 이보다 작으면 '두 번 눌러 두기'.
const double omokMinPitch = 24;

/// 판 위 위치 → 칸 번호. 판 밖이면 null.
int? omokPointAt(Offset p, double side) {
  if (p.dx < 0 || p.dy < 0 || p.dx > side || p.dy > side) return null;
  final pitch = omokPitch(side);
  final inset = omokInset(side);
  int idx(double v) =>
      ((v - inset) / pitch).round().clamp(0, OmokEngine.size - 1);
  return idx(p.dy) * OmokEngine.size + idx(p.dx);
}

/// 화점(3,3)(3,11)(7,7)(11,3)(11,11).
const List<(int, int)> _stars = [(3, 3), (3, 11), (7, 7), (11, 3), (11, 11)];

/// 오목 판(Figma 15). 그림은 CustomPainter 하나, 입력은 판 전체 제스처 하나.
/// 화면 읽기용으로 칸마다 투명한 Semantics를 겹친다.
class OmokBoard extends StatefulWidget {
  const OmokBoard({
    super.key,
    required this.engine,
    required this.side,
    required this.onTapPoint,
    this.preview,
  });

  final OmokEngine engine;
  final double side;

  /// 칸 탭. null이면 둘 수 없음(컴퓨터 차례·끝난 판). [direct]는 화면 읽기에서 바로 두기.
  final void Function(int index, {bool direct})? onTapPoint;

  /// 흐린 미리보기 돌(두 번 눌러 두기).
  final int? preview;

  @override
  State<OmokBoard> createState() => _OmokBoardState();
}

class _OmokBoardState extends State<OmokBoard>
    with SingleTickerProviderStateMixin {
  /// 방금 둔 돌이 내려앉는 정도(0~1).
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    value: 1,
  );
  // 첫 돌을 두기 전의 수를 기억해야 첫 돌도 내려앉는다.
  late int _count;

  @override
  void initState() {
    super.initState();
    _count = widget.engine.moveCount;
  }

  @override
  void didUpdateWidget(OmokBoard old) {
    super.didUpdateWidget(old);
    final count = widget.engine.moveCount;
    final placed = identical(old.engine, widget.engine) && count > _count;
    _count = count;
    if (placed && !MediaQuery.disableAnimationsOf(context)) {
      _drop.forward(from: 0);
    } else if (!placed && _drop.isAnimating && count == 0) {
      _drop.value = 1;
    }
  }

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final OmokBoard(:engine, :side, :onTapPoint, :preview) = widget;
    final l = AppLocalizations.of(context);
    final pitch = omokPitch(side);
    final inset = omokInset(side);
    final last = engine.lastMove;
    final tap = onTapPoint;
    return Semantics(
      container: true,
      label: l.omokBoard,
      child: SizedBox(
        width: side,
        height: side,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: tap == null
              ? null
              : (d) {
                  final i = omokPointAt(d.localPosition, side);
                  if (i != null) tap(i);
                },
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: OmokBoardPainter(
                      board: [
                        for (var i = 0; i < OmokEngine.cellCount; i++)
                          engine.at(i),
                      ],
                      lastMove: last,
                      winLine: engine.winLine,
                      preview: preview,
                      drop: _drop,
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < OmokEngine.cellCount; i++)
                Positioned(
                  left: inset + (i % OmokEngine.size) * pitch - pitch / 2,
                  top: inset + (i ~/ OmokEngine.size) * pitch - pitch / 2,
                  width: pitch,
                  height: pitch,
                  child: Semantics(
                    key: ValueKey('omok-point-$i'),
                    container: true,
                    label: _pointLabel(l, i, last),
                    button: tap != null && engine.at(i) == Stone.none,
                    onTap: tap != null && engine.at(i) == Stone.none
                        ? () => tap(i, direct: true)
                        : null,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _pointLabel(AppLocalizations l, int i, int? last) {
    final engine = widget.engine;
    var content = switch (engine.at(i)) {
      Stone.none => l.omokPointEmpty,
      Stone.black => l.omokPointBlack,
      Stone.white => l.omokPointWhite,
    };
    if (i == last) content = l.omokPointLast(content);
    return l.omokPointLabel(
      i ~/ OmokEngine.size + 1,
      i % OmokEngine.size + 1,
      content,
    );
  }
}

/// 판·줄·화점·돌·빨간 점 그리기.
class OmokBoardPainter extends CustomPainter {
  OmokBoardPainter({
    required this.board,
    required this.lastMove,
    required this.winLine,
    required this.preview,
    this.drop = kAlwaysCompleteAnimation,
  }) : super(repaint: drop);

  /// 마지막 돌이 내려앉는 정도(0~1).
  final Animation<double> drop;
  final List<Stone> board;
  final int? lastMove;
  final List<int> winLine;
  final int? preview;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final pitch = omokPitch(side);
    final inset = omokInset(side);
    Offset pt(int r, int c) => Offset(inset + c * pitch, inset + r * pitch);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & Size(side, side),
        const Radius.circular(12),
      ),
      Paint()..color = GameColors.surface,
    );
    final line = Paint()
      ..color = GameColors.border
      ..strokeWidth = 1;
    final end = inset + (OmokEngine.size - 1) * pitch;
    for (var k = 0; k < OmokEngine.size; k++) {
      final v = inset + k * pitch;
      canvas
        ..drawLine(Offset(inset, v), Offset(end, v), line)
        ..drawLine(Offset(v, inset), Offset(v, end), line);
    }
    final star = Paint()..color = GameColors.omokStar;
    for (final (r, c) in _stars) {
      canvas.drawCircle(pt(r, c), pitch * 5 / 48, star);
    }

    final fullR = pitch * 10 / 24;
    final down = Curves.easeOutCubic.transform(drop.value);
    final ink = Paint()..color = GameColors.ink;
    final white = Paint()..color = GameColors.white;
    final ring = Paint()
      ..color = GameColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < board.length; i++) {
      final s = board[i];
      if (s == Stone.none) continue;
      final o = pt(i ~/ OmokEngine.size, i % OmokEngine.size);
      // 막 둔 돌은 위에서 내려앉듯 큰 데서 제 크기로 온다.
      final stoneR = i == lastMove ? fullR * (1.45 - 0.45 * down) : fullR;
      if (s == Stone.black) {
        canvas.drawCircle(o, stoneR, ink);
      } else {
        canvas
          ..drawCircle(o, stoneR, white)
          ..drawCircle(o, stoneR - 0.75, ring);
      }
    }
    final p = preview;
    if (p != null && board[p] == Stone.none) {
      canvas.drawCircle(
        pt(p ~/ OmokEngine.size, p % OmokEngine.size),
        fullR,
        Paint()..color = GameColors.ink.withValues(alpha: 0.4),
      );
    }
    final dot = Paint()..color = GameColors.red;
    final dots = winLine.isNotEmpty ? winLine : [?lastMove];
    for (final i in dots) {
      canvas.drawCircle(
        pt(i ~/ OmokEngine.size, i % OmokEngine.size),
        pitch * 3 / 24,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(OmokBoardPainter old) =>
      !_sameList(old.board, board) ||
      old.lastMove != lastMove ||
      !_sameList(old.winLine, winLine) ||
      old.preview != preview;

  static bool _sameList<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// 차례 알약의 상태.
enum OmokTurn { mine, thinking, none }

/// 정보 줄(Figma 15): "● 나 ○ 컴퓨터 · 보통" + 오른쪽 차례 알약.
class OmokInfoBar extends StatelessWidget {
  const OmokInfoBar({super.key, required this.level, required this.turn});

  /// 난이도 이름("보통").
  final String level;
  final OmokTurn turn;

  static const _label = TextStyle(
    fontFamily: GameText.family,
    fontSize: 14,
    height: 17 / 14,
    color: GameColors.ink,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 30),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  const ExcludeSemantics(child: _Dot(black: true)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l.omokMe,
                      style: _label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const ExcludeSemantics(child: _Dot(black: false)),
                  const SizedBox(width: 6),
                  Flexible(
                    flex: 3,
                    child: Text(
                      l.omokComputer(level),
                      style: _label.copyWith(color: GameColors.sub),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (turn != OmokTurn.none) ...[
              const SizedBox(width: 8),
              // 큰 글자에서는 알약을 줄여 정보 줄을 넘치지 않게 한다.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: max(0.0, constraints.maxWidth * 0.4),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TurnPill(mine: turn == OmokTurn.mine),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.black});

  final bool black;

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: black ? GameColors.ink : GameColors.white,
      border: black ? null : Border.all(color: GameColors.ink, width: 1.5),
    ),
  );
}

/// 차례 알약: 내 차례(먹색) / 생각 중(옅은 회색).
class TurnPill extends StatelessWidget {
  const TurnPill({super.key, required this.mine});

  final bool mine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('omok-turn'),
        constraints: const BoxConstraints(minWidth: 76, minHeight: 30),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: mine ? GameColors.ink : GameColors.surface,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          mine ? l.omokYourTurn : l.omokThinking,
          maxLines: 1,
          style: TextStyle(
            fontFamily: GameText.family,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 16 / 13,
            color: mine ? GameColors.white : GameColors.sub,
          ),
        ),
      ),
    );
  }
}
