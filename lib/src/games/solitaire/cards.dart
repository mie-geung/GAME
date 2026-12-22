/// 카드 무늬. 순서 = 모으는 곳 자리(Figma 14: 하트·스페이드·다이아몬드·클로버).
/// 이름은 저장·라벨용이다.
enum Suit { heart, spade, diamond, club }

/// 카드 장수.
const int cardCount = 52;

/// 무늬 하나의 장수(A~K).
const int ranksPerSuit = 13;

/// 카드 번호 id(0~51)의 무늬.
Suit suitOf(int id) => Suit.values[id ~/ ranksPerSuit];

/// 카드 번호 id의 숫자(1=A, 11=J, 12=Q, 13=K).
int rankOf(int id) => id % ranksPerSuit + 1;

/// 빨간 카드(하트·다이아몬드)인지.
bool isRed(int id) {
  final s = suitOf(id);
  return s == Suit.heart || s == Suit.diamond;
}

/// 무늬와 숫자로 카드 번호 만들기.
int cardId(Suit suit, int rank) => suit.index * ranksPerSuit + rank - 1;

/// 열에서 [upper] 위에 [lower]를 놓을 수 있는지(색이 다르고 하나 낮음).
bool stacksOn(int lower, int upper) =>
    isRed(lower) != isRed(upper) && rankOf(lower) == rankOf(upper) - 1;
