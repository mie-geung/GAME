import 'dart:math';
import 'dart:ui' show Offset, Rect, Size;

import 'solitaire_engine.dart';

/// 솔리테어 판 위의 한 자리(더미와 그 안의 카드 번호).
typedef SolitaireSpot = ({int pile, int index});

/// 판 크기와 지금 판으로 카드 크기·자리를 계산한다(Figma 14, 393 폭 기준).
///
/// - 카드: `cardW = (W − 32) / (7 + 6 × 0.1377)`, 사이 `cardW × 0.1377`.
/// - 윗줄(덱·버림·빈칸·모으는 곳 4) 아래 `cardH × 24/66` 띄워 열 7개.
/// - 열 간격: 뒷면 `cardH × 12/66`, 앞면 `cardH × 24/66`. 판 높이를 넘으면
///   열마다 뒷면 간격부터 줄이고, 그래도 넘치면 앞면 간격을 줄인다.
class SolitaireLayout {
  SolitaireLayout(this.size, SolitaireEngine engine) {
    cardW = max(0.0, (size.width - 32) / (7 + 6 * gapRatio));
    gap = cardW * gapRatio;
    cardH = cardW * 66 / 46;
    left = (size.width - (7 * cardW + 6 * gap)) / 2;
    columnTop = cardH + cardH * 24 / 66;
    final baseDown = cardH * 12 / 66;
    final baseUp = cardH * 24 / 66;
    final avail = size.height - columnTop - cardH;
    for (var c = 0; c < SolitaireEngine.columnCount; c++) {
      final len = engine.column(c).length;
      final down = engine.faceDownCount(c);
      final up = len - down;
      var dDown = baseDown;
      var dUp = baseUp;
      double need() => down * dDown + max(0, up - 1) * dUp;
      if (need() > avail && down > 0) {
        dDown = max(cardH * 4 / 66, (avail - max(0, up - 1) * dUp) / down);
      }
      if (need() > avail && up > 1) {
        dUp = max(2.0, (avail - down * dDown) / (up - 1));
      }
      final ys = <double>[];
      var y = columnTop;
      for (var i = 0; i < len; i++) {
        ys.add(y);
        y += i < down ? dDown : dUp;
      }
      _columnYs.add(ys);
    }
    _engine = engine;
  }

  /// 카드 폭에 대한 열 사이 비율(Figma 6.33 / 46).
  static const double gapRatio = 0.1377;

  final Size size;
  late final SolitaireEngine _engine;
  late final double cardW;
  late final double cardH;
  late final double gap;
  late final double left;

  /// 열 영역의 위(판 위에서부터).
  late final double columnTop;

  final List<List<double>> _columnYs = [];

  /// 카드 모서리.
  double get radius => cardW * 6 / 46;

  double _slotX(int slot) => left + slot * (cardW + gap);

  /// 더미 자리 칸(윗줄: 0 덱, 1 버림, 3~6 모으는 곳 / 열: 열 맨 위 카드 자리).
  Rect slotRect(int pile) {
    if (pile == SolitaireEngine.stock) return _rect(_slotX(0), 0);
    if (pile == SolitaireEngine.waste) return _rect(_slotX(1), 0);
    if (SolitaireEngine.isFoundation(pile)) {
      return _rect(_slotX(3 + pile - SolitaireEngine.foundation0), 0);
    }
    return _rect(_slotX(pile - SolitaireEngine.column0), columnTop);
  }

  Rect _rect(double x, double y) => Rect.fromLTWH(x, y, cardW, cardH);

  /// 더미 [pile]의 [index]번 카드 자리.
  Rect cardRect(int pile, int index) {
    if (SolitaireEngine.isColumn(pile)) {
      final c = pile - SolitaireEngine.column0;
      return _rect(_slotX(c), _columnYs[c][index]);
    }
    return slotRect(pile);
  }

  /// 열 [c]의 카드 [index]의 위 y(테스트용).
  double columnY(int c, int index) => _columnYs[c][index];

  /// 판 위 점 [p]에 보이는 카드(위 층부터). 빈 자리면 index −1. 없으면 null.
  SolitaireSpot? hit(Offset p) {
    for (var c = 0; c < SolitaireEngine.columnCount; c++) {
      final pile = SolitaireEngine.column0 + c;
      final len = _engine.column(c).length;
      for (var i = len - 1; i >= 0; i--) {
        if (cardRect(pile, i).contains(p)) return (pile: pile, index: i);
      }
      if (len == 0 && slotRect(pile).contains(p)) {
        return (pile: pile, index: -1);
      }
    }
    for (
      var pile = SolitaireEngine.foundation0;
      pile < SolitaireEngine.column0;
      pile++
    ) {
      if (slotRect(pile).contains(p)) {
        return (pile: pile, index: _engine.pileCards(pile).length - 1);
      }
    }
    for (final pile in [SolitaireEngine.waste, SolitaireEngine.stock]) {
      if (slotRect(pile).contains(p)) {
        return (pile: pile, index: _engine.pileCards(pile).length - 1);
      }
    }
    return null;
  }

  /// 끄는 묶음 첫 카드의 가운데 점 [center]가 들어간 놓을 곳(없으면 null).
  /// 모으는 곳은 한 장일 때만, 카드 사각형을 gap/2 넓힌 곳.
  /// 열은 그 열 폭을 양쪽 gap/2 넓히고, 열 영역 위 − gap/2부터 아래 끝까지.
  int? dropTarget(Offset center, {required int count}) {
    final half = gap / 2;
    if (count == 1) {
      for (
        var pile = SolitaireEngine.foundation0;
        pile < SolitaireEngine.column0;
        pile++
      ) {
        if (slotRect(pile).inflate(half).contains(center)) return pile;
      }
    }
    if (center.dy < columnTop - half) return null;
    for (var c = 0; c < SolitaireEngine.columnCount; c++) {
      final x = _slotX(c);
      if (center.dx >= x - half && center.dx <= x + cardW + half) {
        return SolitaireEngine.column0 + c;
      }
    }
    return null;
  }
}
