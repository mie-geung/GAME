import 'package:game/src/games/solitaire/cards.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';

/// 카드 글자 → 번호. 예: 'Ah', '10s', 'Kd', '7c'.
int card(String s) {
  final suit = switch (s[s.length - 1]) {
    'h' => Suit.heart,
    's' => Suit.spade,
    'd' => Suit.diamond,
    'c' => Suit.club,
    _ => throw ArgumentError(s),
  };
  final r = s.substring(0, s.length - 1);
  final rank = switch (r) {
    'A' => 1,
    'J' => 11,
    'Q' => 12,
    'K' => 13,
    _ => int.parse(r),
  };
  return cardId(suit, rank);
}

List<int> cards(String s) =>
    s.trim().isEmpty ? [] : s.trim().split(RegExp(r'\s+')).map(card).toList();

/// 판 JSON 만들기. 따로 적지 않은 카드는 모두 덱([stock] 뒤가 아니라 앞)에 넣는다.
/// [cols]는 7개, 각 열은 글자(아래 카드부터). [down]이 없으면 모두 앞면.
Map<String, Object?> solitaireState({
  List<String> cols = const ['', '', '', '', '', '', ''],
  List<int>? down,
  List<int> found = const [0, 0, 0, 0],
  String waste = '',
  String? stock,
  int moves = 0,
  List<int> undo = const [],
}) {
  final colCards = [for (final c in cols) cards(c)];
  final wasteCards = cards(waste);
  final used = <int>{
    ...colCards.expand((c) => c),
    ...wasteCards,
    for (final s in Suit.values)
      for (var r = 1; r <= found[s.index]; r++) cardId(s, r),
  };
  final List<int> stockCards;
  if (stock != null) {
    stockCards = cards(stock);
  } else {
    stockCards = [
      for (var i = 0; i < cardCount; i++)
        if (!used.contains(i)) i,
    ];
  }
  return {
    'stock': stockCards,
    'waste': wasteCards,
    'found': found,
    'cols': colCards,
    'down': down ?? List<int>.filled(7, 0),
    'moves': moves,
    'undo': undo,
  };
}

SolitaireEngine solitaireFrom({
  List<String> cols = const ['', '', '', '', '', '', ''],
  List<int>? down,
  List<int> found = const [0, 0, 0, 0],
  String waste = '',
  String? stock,
  int moves = 0,
}) => SolitaireEngine.fromJson(
  solitaireState(
    cols: cols,
    down: down,
    found: found,
    waste: waste,
    stock: stock,
    moves: moves,
  ),
)!;

/// 열 c의 더미 번호.
int col(int c) => SolitaireEngine.column0 + c;

/// 무늬 모으는 곳의 더미 번호.
int fnd(Suit s) => SolitaireEngine.foundation0 + s.index;
