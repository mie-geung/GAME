import 'dart:math';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import '../../widgets/impact.dart';
import 'cards.dart';
import 'solitaire_engine.dart';
import 'solitaire_layout.dart';

/// 카드가 자리를 옮길 때 움직이는 시간.
const Duration solitaireMoveDuration = Duration(milliseconds: 200);

/// 카드 숫자 글자(A, 2~10, J, Q, K). 카드 그림의 일부라 번역하지 않는다.
String rankFace(int rank) => switch (rank) {
  1 => 'A',
  11 => 'J',
  12 => 'Q',
  13 => 'K',
  _ => '$rank',
};

/// 무늬 이름(화면 읽기용).
String suitName(AppLocalizations l, Suit s) => switch (s) {
  Suit.heart => l.suitHeart,
  Suit.spade => l.suitSpade,
  Suit.diamond => l.suitDiamond,
  Suit.club => l.suitClub,
};

/// 숫자 이름(화면 읽기용). 2~10은 숫자 그대로.
String rankName(AppLocalizations l, int rank) => switch (rank) {
  1 => l.rankAce,
  11 => l.rankJack,
  12 => l.rankQueen,
  13 => l.rankKing,
  _ => '$rank',
};

/// 카드 한 장의 화면 읽기 이름("하트 7" / "7 of hearts").
String cardLabel(AppLocalizations l, int id) =>
    l.solitaireCard(rankName(l, rankOf(id)), suitName(l, suitOf(id)));

/// 솔리테어 판(Figma 14). 카드 52장을 `AnimatedPositioned`로 그리고,
/// 판 전체에 제스처 하나를 단다(탭 = 자동 이동, 끌기 = 옮기기).
class SolitaireBoard extends StatefulWidget {
  const SolitaireBoard({
    super.key,
    required this.engine,
    required this.enabled,
    required this.onStock,
    required this.onTapCard,
    required this.onDrop,
    this.flyDuration = solitaireMoveDuration,
  });

  final SolitaireEngine engine;

  /// false면 모든 입력을 무시한다(끝난 판·자동 정리 중·멈춤).
  final bool enabled;

  /// 덱(또는 빈 덱 자리) 탭.
  final VoidCallback onStock;

  /// 버림 맨 위·열의 앞면 카드 탭.
  final void Function(int pile, int index) onTapCard;

  /// 끌어서 놓기. 옮겼으면 true.
  final bool Function(int from, int index, int to) onDrop;

  /// 카드 움직임 시간(자동 정리는 250ms).
  final Duration flyDuration;

  @override
  State<SolitaireBoard> createState() => SolitaireBoardState();
}

class SolitaireBoardState extends State<SolitaireBoard>
    with SingleTickerProviderStateMixin {
  /// 끄는 중인 묶음(출발 더미·첫 카드 자리·카드들).
  ({int from, int index, List<int> cards})? _drag;

  /// 손에 든(또는 놓아서 제자리로 가는) 카드가 자리에서 떨어진 거리.
  /// 끄는 동안 판 전체를 다시 만들지 않고 이 카드들만 옮긴다.
  final ValueNotifier<Offset> _delta = ValueNotifier(Offset.zero);

  /// 놓은 뒤 제자리로 미끄러지는 카드.
  Set<int> _settling = const {};
  Offset _settleFrom = Offset.zero;
  late final AnimationController _settle =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 160),
        )
        ..addListener(() {
          final k = Curves.easeOutCubic.transform(_settle.value);
          _delta.value = _settleFrom * (1 - k);
        })
        ..addStatusListener((s) {
          if (s.isCompleted && mounted) setState(() => _settling = const {});
        });

  /// 카드가 있던 더미. 더미를 옮긴 카드는 날아가는 동안 맨 위에 그린다.
  Map<int, int> _pileOf = {};
  Set<int> _flying = {};

  @override
  void dispose() {
    _settle.dispose();
    _delta.dispose();
    super.dispose();
  }

  /// 든 카드를 놓아 제자리까지 미끄러지게 한다. [from]은 지금 떨어진 거리.
  void _release(List<int> cards, Offset from) {
    if (MediaQuery.disableAnimationsOf(context) || from == Offset.zero) {
      _settling = const {};
      _delta.value = Offset.zero;
      return;
    }
    _settling = cards.toSet();
    _settleFrom = from;
    _settle.forward(from: 0);
  }

  void _stopSettling() {
    _settle.stop();
    _settling = const {};
    _delta.value = Offset.zero;
  }

  SolitaireLayout? _layout;

  bool get isDragging => _drag != null;

  @override
  void didUpdateWidget(SolitaireBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || !identical(oldWidget.engine, widget.engine)) {
      _drag = null;
      // 이긴 순간에도 마지막 카드는 제자리까지 간다.
      if (!identical(oldWidget.engine, widget.engine)) {
        _stopSettling();
        _pileOf = {};
        _flying = {};
      } else if (_settling.isEmpty) {
        _delta.value = Offset.zero;
      }
    }
  }

  /// 끌기를 멈추고 묶음을 원래 자리로.
  void cancelDrag() {
    final drag = _drag;
    if (drag == null) return;
    setState(() {
      _drag = null;
      _release(drag.cards, _delta.value);
    });
  }

  // ---- 제스처 ----

  void _tapUp(TapUpDetails d) {
    final layout = _layout;
    if (!widget.enabled || layout == null || _drag != null) return;
    final spot = layout.hit(d.localPosition);
    if (spot == null) return;
    final e = widget.engine;
    if (spot.pile == SolitaireEngine.stock) {
      widget.onStock();
    } else if (spot.pile == SolitaireEngine.waste) {
      if (spot.index >= 0) widget.onTapCard(spot.pile, spot.index);
    } else if (SolitaireEngine.isColumn(spot.pile)) {
      final c = spot.pile - SolitaireEngine.column0;
      if (spot.index >= e.faceDownCount(c)) {
        widget.onTapCard(spot.pile, spot.index);
      }
    }
  }

  void _panStart(DragStartDetails d) {
    final layout = _layout;
    if (!widget.enabled || layout == null) return;
    final spot = layout.hit(d.localPosition);
    if (spot == null || spot.index < 0) return;
    final e = widget.engine;
    final pile = spot.pile;
    final cards = e.pileCards(pile);
    final bool ok;
    if (SolitaireEngine.isColumn(pile)) {
      ok = spot.index >= e.faceDownCount(pile - SolitaireEngine.column0);
    } else {
      ok =
          (pile == SolitaireEngine.waste ||
              SolitaireEngine.isFoundation(pile)) &&
          spot.index == cards.length - 1;
    }
    if (!ok) return;
    setState(() {
      _stopSettling();
      _drag = (from: pile, index: spot.index, cards: cards.sublist(spot.index));
    });
  }

  void _panUpdate(DragUpdateDetails d) {
    if (_drag == null) return;
    _delta.value += d.delta;
  }

  void _panEnd(DragEndDetails _) {
    final drag = _drag;
    final layout = _layout;
    if (drag == null || layout == null) return;
    final held = layout.cardRect(drag.from, drag.index).shift(_delta.value);
    final center = held.center;
    final to = layout.dropTarget(center, count: drag.cards.length);
    final moved =
        widget.enabled &&
        to != null &&
        to != drag.from &&
        widget.onDrop(drag.from, drag.index, to);
    setState(() {
      _drag = null;
      // 옮겼으면 새 자리에서, 아니면 원래 자리에서 떨어진 만큼 미끄러진다.
      final home = moved ? _homeOf(drag.cards.first) : null;
      _release(
        drag.cards,
        home == null ? _delta.value : held.topLeft - home.topLeft,
      );
    });
  }

  /// 카드 [id]가 지금 있는 자리(규칙이 바뀐 뒤 새로 계산).
  Rect? _homeOf(int id) {
    final size = _layout?.size;
    if (size == null) return null;
    final layout = SolitaireLayout(size, widget.engine);
    for (var pile = 0; pile < SolitaireEngine.pileCount; pile++) {
      final i = widget.engine.pileCards(pile).indexOf(id);
      if (i >= 0) return layout.cardRect(pile, i);
    }
    return null;
  }

  // ---- 화면 ----

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: l.solitaireBoard,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final layout = SolitaireLayout(size, widget.engine);
          _layout = layout;
          return QuickDrag(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // 화면 읽기는 카드마다 단 동작을 쓴다(판 전체 끌기 동작은 숨김).
              excludeFromSemantics: true,
              // 끌기 시작 자리 = 손가락을 댄 곳. 기본값(start)이면 손가락이 끌기 문턱
              // (약 18~36px)만큼 움직인 뒤의 자리로 카드를 찾아서, 열의 좁은 띠(앞면 24,
              // 뒷면 12)를 잡고 끌면 옆·위 카드가 잡히고 카드가 손가락보다 뒤처진다.
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: _tapUp,
              onPanStart: _panStart,
              onPanUpdate: _panUpdate,
              onPanEnd: _panEnd,
              onPanCancel: cancelDrag,
              child: RepaintBoundary(
                child: SizedBox.fromSize(
                  size: size,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (
                        var pile = 0;
                        pile < SolitaireEngine.pileCount;
                        pile++
                      )
                        _slot(l, layout, pile),
                      ..._cards(context, l, layout),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slot(AppLocalizations l, SolitaireLayout layout, int pile) {
    final e = widget.engine;
    final rect = layout.slotRect(pile);
    final r = BorderRadius.circular(layout.radius);
    Widget? child;
    if (pile == SolitaireEngine.stock) {
      if (e.stockCards.isEmpty) {
        final canRecycle = e.wasteCards.isNotEmpty;
        child = Semantics(
          container: true,
          button: canRecycle,
          label: canRecycle ? l.solitaireRecycle : null,
          onTap: canRecycle && widget.enabled ? widget.onStock : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: GameColors.surface,
              borderRadius: r,
            ),
            child: canRecycle
                ? Center(
                    child: Icon(
                      Icons.refresh,
                      size: layout.cardW * 20 / 46,
                      color: GameColors.border,
                    ),
                  )
                : null,
          ),
        );
      }
    } else if (SolitaireEngine.isFoundation(pile)) {
      final suit = Suit.values[pile - SolitaireEngine.foundation0];
      final empty = e.foundationCount(suit) == 0;
      child = Semantics(
        container: empty,
        label: empty ? l.solitaireFoundationEmpty(suitName(l, suit)) : null,
        child: DecoratedBox(
          decoration: BoxDecoration(color: GameColors.surface, borderRadius: r),
          child: Center(
            child: CustomPaint(
              size: Size.square(layout.cardW * 20 / 46),
              painter: SuitPainter(suit, GameColors.border),
            ),
          ),
        ),
      );
    } else if (SolitaireEngine.isColumn(pile)) {
      final c = pile - SolitaireEngine.column0;
      final empty = e.column(c).isEmpty;
      child = Semantics(
        container: empty,
        label: empty ? l.solitaireColumnEmpty(c + 1) : null,
        child: DecoratedBox(
          decoration: BoxDecoration(color: GameColors.surface, borderRadius: r),
        ),
      );
    }
    return Positioned.fromRect(
      key: Key('pile-$pile'),
      rect: rect,
      child: child ?? const SizedBox.shrink(),
    );
  }

  List<Widget> _cards(
    BuildContext context,
    AppLocalizations l,
    SolitaireLayout layout,
  ) {
    final e = widget.engine;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final drag = _drag;
    final out = <Widget>[];
    final flying = <Widget>[];
    final held = <Widget>[];
    final piles = <int, int>{};

    void add(
      int pile,
      int index,
      int id, {
      required bool faceUp,
      required bool visible,
      required bool isTop,
      String? label,
      String? value,
      VoidCallback? onTap,
    }) {
      final inDrag = drag != null && drag.from == pile && index >= drag.index;
      final inHand = inDrag || _settling.contains(id);
      final rect = layout.cardRect(pile, index);
      final duration = !animate || inHand ? Duration.zero : widget.flyDuration;
      piles[id] = pile;
      final was = _pileOf[id];
      if (duration == Duration.zero || !visible) {
        _flying.remove(id);
      } else if (was != null && was != pile) {
        _flying.add(id);
      }
      final Widget face = visible
          ? Semantics(
              container: true,
              button: onTap != null,
              label: label,
              value: value,
              onTap: onTap,
              child: ExcludeSemantics(
                child: _Flip(
                  faceUp: faceUp,
                  animate: animate,
                  builder: (up) => CardView(
                    card: id,
                    faceUp: up,
                    showBigSuit: isTop,
                    width: layout.cardW,
                    height: layout.cardH,
                  ),
                ),
              ),
            )
          : const SizedBox.shrink();
      final w = AnimatedPositioned(
        key: Key('card-$id'),
        duration: duration,
        curve: Curves.easeOutCubic,
        left: rect.left,
        top: rect.top,
        width: rect.width,
        height: rect.height,
        onEnd: () => _flying.remove(id),
        child: ValueListenableBuilder(
          valueListenable: inHand ? _delta : _still,
          builder: (context, at, child) =>
              Transform.translate(offset: at, child: child),
          child: AnimatedScale(
            // 든 카드는 살짝 커져서 손에 들린 느낌이 난다.
            scale: inDrag ? 1.06 : 1,
            duration: animate
                ? const Duration(milliseconds: 90)
                : Duration.zero,
            child: face,
          ),
        ),
      );
      (inHand ? held : (_flying.contains(id) ? flying : out)).add(w);
    }

    final enabled = widget.enabled;
    // 덱: 맨 위 1장만 그린다(나머지는 같은 자리에 겹쳐 둔다).
    final stock = e.stockCards;
    for (var i = 0; i < stock.length; i++) {
      final top = i == stock.length - 1;
      add(
        SolitaireEngine.stock,
        i,
        stock[i],
        faceUp: false,
        visible: top,
        isTop: top,
        label: top ? l.solitaireStock(stock.length) : null,
        onTap: top && enabled ? widget.onStock : null,
      );
    }
    final waste = e.wasteCards;
    // 버림 맨 위를 끄는 동안에는 그 아래 카드가 보인다.
    // 맨 위 카드가 아직 날아오는 중일 때도 그렇다.
    bool arriving(int id, int pile) =>
        animate && (_flying.contains(id) || (_pileOf[id] ?? pile) != pile);
    final wasteUnder =
        drag?.from == SolitaireEngine.waste ||
            (waste.isNotEmpty && arriving(waste.last, SolitaireEngine.waste))
        ? waste.length - 2
        : -1;
    for (var i = 0; i < waste.length; i++) {
      final top = i == waste.length - 1;
      add(
        SolitaireEngine.waste,
        i,
        waste[i],
        faceUp: true,
        visible: top || i == wasteUnder,
        isTop: top || i == wasteUnder,
        label: top ? l.solitaireWaste : null,
        value: top ? cardLabel(l, waste[i]) : null,
        onTap: top && enabled
            ? () => widget.onTapCard(SolitaireEngine.waste, i)
            : null,
      );
    }
    for (final s in Suit.values) {
      final pile = SolitaireEngine.foundation0 + s.index;
      final cards = e.pileCards(pile);
      final under =
          drag?.from == pile ||
              (cards.isNotEmpty &&
                  (arriving(cards.last, pile) ||
                      _settling.contains(cards.last)))
          ? cards.length - 2
          : -1;
      for (var i = 0; i < cards.length; i++) {
        final top = i == cards.length - 1;
        add(
          pile,
          i,
          cards[i],
          faceUp: true,
          visible: top || i == under,
          isTop: top || i == under,
          label: top
              ? l.solitaireFoundation(suitName(l, s), cardLabel(l, cards[i]))
              : null,
        );
      }
    }
    for (var c = 0; c < SolitaireEngine.columnCount; c++) {
      final pile = SolitaireEngine.column0 + c;
      final cards = e.column(c);
      final down = e.faceDownCount(c);
      for (var i = 0; i < cards.length; i++) {
        final up = i >= down;
        add(
          pile,
          i,
          cards[i],
          faceUp: up,
          visible: true,
          isTop: i == cards.length - 1,
          label: up ? cardLabel(l, cards[i]) : l.solitaireFaceDown,
          onTap: up && enabled ? () => widget.onTapCard(pile, i) : null,
        );
      }
    }
    _pileOf = piles;
    return [...out, ...flying, ...held];
  }

  static final ValueNotifier<Offset> _still = ValueNotifier(Offset.zero);
}

/// 앞뒤가 바뀔 때 카드가 옆으로 접혔다 펴지며 뒤집힌다.
class _Flip extends StatelessWidget {
  const _Flip({
    required this.faceUp,
    required this.animate,
    required this.builder,
  });

  final bool faceUp, animate;
  final Widget Function(bool faceUp) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: faceUp ? 1 : 0),
    duration: animate ? const Duration(milliseconds: 200) : Duration.zero,
    builder: (context, v, _) => Transform.scale(
      scaleX: max(0.02, (v * 2 - 1).abs()),
      child: builder(v >= 0.5),
    ),
  );
}

/// 카드 한 장(앞면: 흰 바탕 + 숫자·무늬 / 뒷면: 먹색 + 안쪽 선).
class CardView extends StatelessWidget {
  const CardView({
    super.key,
    required this.card,
    required this.faceUp,
    required this.width,
    required this.height,
    this.showBigSuit = false,
  });

  final int card;
  final bool faceUp;
  final double width;
  final double height;

  /// 맨 위 카드만 가운데 아래쪽에 큰 무늬를 그린다.
  final bool showBigSuit;

  @override
  Widget build(BuildContext context) {
    final u = width / 46;
    final radius = BorderRadius.circular(6 * u);
    if (!faceUp) {
      return CustomPaint(
        size: Size(width, height),
        painter: CardBackPainter(
          radius: 6 * u,
          innerRadius: 4 * u,
          inset: 4 * u,
        ),
      );
    }
    final color = isRed(card) ? GameColors.cardRed : GameColors.ink;
    final suit = suitOf(card);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: GameColors.white,
        borderRadius: radius,
        border: Border.all(color: GameColors.border),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: 5 * u,
            top: 3 * u,
            child: Text(
              rankFace(rankOf(card)),
              textScaler: TextScaler.noScaling,
              maxLines: 1,
              style: TextStyle(
                fontFamily: GameText.family,
                fontSize: max(1, 13 * u),
                fontWeight: FontWeight.w600,
                height: 16 / 13,
                letterSpacing: -0.5 * u,
                color: color,
              ),
            ),
          ),
          Positioned(
            right: 5 * u,
            top: 5 * u,
            width: 12 * u,
            height: 12 * u,
            child: CustomPaint(painter: SuitPainter(suit, color)),
          ),
          if (showBigSuit)
            Positioned(
              left: (width - 26 * u) / 2,
              top: height * 30 / 66,
              width: 26 * u,
              height: 26 * u,
              child: CustomPaint(painter: SuitPainter(suit, color)),
            ),
        ],
      ),
    );
  }
}

/// 카드 뒷면: 먹색 채움 + 안쪽에 띄운 모서리 둥근 선.
class CardBackPainter extends CustomPainter {
  const CardBackPainter({
    required this.radius,
    required this.innerRadius,
    required this.inset,
  });

  final double radius;
  final double innerRadius;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(outer, Paint()..color = GameColors.ink);
    final inner = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(inset + 0.5),
      Radius.circular(innerRadius),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..color = GameColors.cardBackLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(CardBackPainter old) =>
      old.radius != radius ||
      old.innerRadius != innerRadius ||
      old.inset != inset;
}

/// 카드 무늬를 직접 그린다(무늬 글자는 글꼴에 없거나 그림 문자로 바뀔 수 있어서).
class SuitPainter extends CustomPainter {
  const SuitPainter(this.suit, this.color);

  final Suit suit;
  final Color color;

  /// 한 변 1인 상자 안의 하트 모양. [map]으로 점을 옮길 수 있다(스페이드).
  static Path _heart(Offset Function(double x, double y) map) {
    final p = Path();
    void move(double x, double y) {
      final o = map(x, y);
      p.moveTo(o.dx, o.dy);
    }

    void curve(List<double> v) {
      final a = map(v[0], v[1]), b = map(v[2], v[3]), c = map(v[4], v[5]);
      p.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
    }

    move(0.5, 0.96);
    curve([0.16, 0.72, 0.0, 0.52, 0.0, 0.31]);
    curve([0.0, 0.13, 0.13, 0.03, 0.27, 0.03]);
    curve([0.38, 0.03, 0.46, 0.1, 0.5, 0.21]);
    curve([0.54, 0.1, 0.62, 0.03, 0.73, 0.03]);
    curve([0.87, 0.03, 1.0, 0.13, 1.0, 0.31]);
    curve([1.0, 0.52, 0.84, 0.72, 0.5, 0.96]);
    p.close();
    return p;
  }

  /// 한 변 1인 상자 안의 무늬 모양.
  static Path unitPath(Suit suit) {
    switch (suit) {
      case Suit.heart:
        return _heart((x, y) => Offset(x, y));
      case Suit.diamond:
        return Path()..addPolygon(const [
          Offset(0.5, 0.02),
          Offset(0.86, 0.5),
          Offset(0.5, 0.98),
          Offset(0.14, 0.5),
        ], true);
      case Suit.spade:
        // 하트를 뒤집어 조금 줄이고 아래에 줄기를 단다.
        return _heart((x, y) => Offset(0.04 + x * 0.92, 0.84 - y * 0.82))
          ..addPolygon(const [
            Offset(0.5, 0.6),
            Offset(0.67, 0.98),
            Offset(0.33, 0.98),
          ], true);
      case Suit.club:
        return Path()
          ..addOval(
            Rect.fromCircle(center: const Offset(0.5, 0.26), radius: 0.22),
          )
          ..addOval(
            Rect.fromCircle(center: const Offset(0.26, 0.58), radius: 0.22),
          )
          ..addOval(
            Rect.fromCircle(center: const Offset(0.74, 0.58), radius: 0.22),
          )
          ..addOval(
            Rect.fromCircle(center: const Offset(0.5, 0.5), radius: 0.14),
          )
          ..addPolygon(const [
            Offset(0.5, 0.55),
            Offset(0.67, 0.98),
            Offset(0.33, 0.98),
          ], true);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width, size.height)
      ..drawPath(unitPath(suit), Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(SuitPainter old) => old.suit != suit || old.color != color;
}
