import 'dart:math';

import '../solitaire/cards.dart';
import 'finale_stage.dart';

class PathCard {
  PathCard(this.suit, this.rank, {this.faceDown = false});
  final Suit suit;

  /// 1(A)~13(K).
  final int rank;

  /// 가까이 올 때까지 뒷면인지.
  bool faceDown;

  bool get red => suit == Suit.heart || suit == Suit.diamond;
}

/// 5. 솔리테어: 빨강과 검정을 번갈아 밟으며 떨어지는 카드 위를 건넌다.
class CardsStage extends FinaleStage {
  CardsStage({required super.lap, required this._random}) {
    _deal();
  }

  final Random _random;

  @override
  StageId get id => StageId.cards;

  late final int rows = switch (lap) {
    1 => 32,
    2 => 36,
    _ => 40,
  };

  /// 줄마다 왼쪽·오른쪽 카드. 0줄은 출발 카드(왼쪽·오른쪽 같음).
  final List<List<PathCard>> track = [];

  /// 3바퀴: 천장 쪽에서 함께 걷는 둘째의 카드.
  final List<List<PathCard>> mirror = [];

  int row = 0;
  int side = 0;
  double viewRow = 0;
  double viewSide = 0;

  /// 지금 카드에 선 뒤 흐른 시간.
  double stood = 0;

  /// 떨어지기 시작한 카드(줄, 쪽)와 그 시각(그림용).
  final Map<(int, int), double> _fallen = {};

  /// 잘못 밟은 카드가 떨어지는 중이면 그 시각.
  double? slipAt;

  /// 한 카드 위에서 버틸 수 있는 시간.
  double get patience => max(1.05, 2.3 - lap * 0.2 - row * 0.022);

  /// 카드가 떨어지기 시작한 뒤 흐른 시간. 아직 붙어 있으면 null.
  double? fallenFor(int r, int s) {
    final at = _fallen[(r, s)];
    return at == null ? null : time + after - at;
  }

  /// 주인공이 카드와 함께 떨어진 시간.
  double get slipping => slipAt == null ? 0 : time + after - slipAt!;

  /// [t]초 동안 떨어진 거리(세계 px). 갈수록 빨라져 화면 밖까지 간다.
  static double fallOf(double t) => t <= 0 ? 0 : 60 * t + 1000 * t * t;

  @override
  bool get settling => slipAt != null && slipping < 0.6;

  bool get hopping => (viewRow - row).abs() > 0.05;

  @override
  double get progress => row / rows;

  /// 옆 카드까지의 거리와 카드 앞뒤 길이(원근 좌표).
  static const lane = 0.62,
      frontDepth = 1.06,
      rowDepth = 0.58,
      cardDepth = 0.42;
  double get horizon => lap == 3 ? 450 : 170;
  double get drop => lap == 3 ? 330 : 690;

  @override
  double get focusY => horizon + drop / 1.25;

  @override
  (double, double) get heroAt =>
      (worldW / 2 + (viewSide * 2 - 1) * lane * 170 / 1.25, focusY);

  bool _faceDownAt(int r) => r > 6 && _random.nextDouble() < 0.12 + lap * 0.06;

  PathCard _card(bool red, int rank) => PathCard(
    red
        ? (_random.nextBool() ? Suit.heart : Suit.diamond)
        : (_random.nextBool() ? Suit.spade : Suit.club),
    rank,
  );

  void _deal() {
    var red = _random.nextBool();
    var red2 = _random.nextBool();
    var rank = 13;
    final first = _card(red, rank);
    track.add([first, first]);
    if (lap == 3) {
      final m = _card(red2, rank);
      mirror.add([m, m]);
    }
    for (var r = 1; r <= rows; r++) {
      red = !red;
      red2 = !red2;
      rank = rank == 1 ? 13 : rank - 1;
      final right = _random.nextInt(2);
      track.add(_pair(red, rank, right));
      if (lap == 3) mirror.add(_pair(red2, rank, right));
      if (_faceDownAt(r)) {
        // 3바퀴는 위아래 가운데 한쪽만 뒤집어, 다른 쪽을 보고 알 수 있다.
        final pair = lap == 3 && _random.nextBool() ? mirror[r] : track[r];
        pair[0].faceDown = true;
        pair[1].faceDown = true;
      }
    }
  }

  List<PathCard> _pair(bool red, int rank, int right) {
    final good = _card(red, rank);
    // 2바퀴부터는 색이 맞아도 숫자가 틀린 카드가 섞인다.
    final wrongRank = lap >= 2 && _random.nextBool();
    var other = (rank + 1 + _random.nextInt(11)) % 13 + 1;
    if (other == rank) other = other % 13 + 1;
    final bad = wrongRank
        ? _card(red, other)
        : _card(!red, lap == 1 ? 1 + _random.nextInt(13) : rank);
    return right == 0 ? [good, bad] : [bad, good];
  }

  /// [s] 쪽 카드가 다음에 밟을 수 있는 카드인지.
  bool isRight(int s) {
    if (row >= rows) return true;
    return _fits(track[row][side], track[row + 1][s]) &&
        (lap < 3 || _fits(mirror[row][side], mirror[row + 1][s]));
  }

  bool _fits(PathCard from, PathCard to) {
    if (from.red == to.red) return false;
    if (lap == 1) return true;
    return to.rank == (from.rank == 1 ? 13 : from.rank - 1);
  }

  /// 뛰는 동안 미리 누른 쪽. 내려앉자마자 이어서 뛴다.
  int? _next;
  bool _inAir = false;

  @override
  void step(double dt) {
    viewRow = approach(viewRow, row.toDouble(), 6.5 * dt);
    viewSide = approach(viewSide, side.toDouble(), 6.5 * dt);
    if (_inAir && !hopping) {
      // 카드에 내려앉는 순간.
      _inAir = false;
      bump(side == 0 ? -1.5 : 1.5, slipAt == null ? 8 : 4);
    }
    // 뒤집힌 카드는 바로 앞에 오면 앞면이 된다.
    final next = row + 1;
    if (next <= rows && !hopping) {
      for (final c in [...track[next], if (lap == 3) ...mirror[next]]) {
        if (c.faceDown && stood > 0.28) {
          c.faceDown = false;
          cue(StageCue.tap);
        }
      }
    }
    final slip = slipAt;
    if (slip != null) {
      if (time - slip > 0.35) {
        // 연습 시간에 디딘 걸음은 떨어지는 사이 5초가 지나도 봐준다.
        if (_slipFree || !fail()) _back();
      }
      return;
    }
    if (hopping) return;
    if (row >= rows) {
      clear();
      return;
    }
    final pressed = _next;
    if (pressed != null) {
      _next = null;
      hop(pressed);
      return;
    }
    // 연습 시간에는 재촉하지 않는다.
    stood = inGrace ? min(stood + dt, 0.5) : stood + dt;
    if (!inGrace && stood > patience) {
      _fallen[(row, side)] = slipAt = time;
      fail();
    }
  }

  /// 연습 시간에 잘못 밟으면 앞 카드로 돌아온다.
  void _back() {
    slipAt = null;
    _next = null;
    row -= 1;
    side = _lastSide;
    // 돌아온 카드는 다시 붙어 있다. 잘못 밟은 카드는 떨어져 없어진다.
    _fallen.remove((row, side));
    viewRow = row.toDouble();
    viewSide = side.toDouble();
    stood = 0;
  }

  int _lastSide = 0;
  bool _slipFree = false;

  /// 왼쪽(0)이나 오른쪽(1) 카드로 뛴다.
  void hop(int s) {
    if (!isPlaying || slipAt != null || row >= rows) return;
    if (hopping) {
      // 거의 다 뛰었을 때 누른 것은 버리지 않는다.
      if (row - viewRow < 0.7) _next = s;
      return;
    }
    _next = null;
    _inAir = true;
    bump(0, -3);
    final ok = isRight(s);
    _fallen[(row, side)] = time;
    _lastSide = side;
    row += 1;
    side = s;
    stood = 0;
    if (ok) {
      cue(StageCue.tap);
    } else {
      slipAt = time;
      _fallen.putIfAbsent((row, s), () => time);
      _slipFree = inGrace;
      cue(StageCue.danger);
    }
  }

  @override
  bool get manyFingers => true;

  /// 닿아 있던 손가락으로 저절로 뛰지는 않는다.
  @override
  void pointerResume(double px, double py) {}

  @override
  void pointerCancel() => _next = null;

  @override
  void pointerDown(double px, double py) => hop(px < worldW / 2 ? 0 : 1);

  @override
  void keyDown(StageKey k) {
    if (k == StageKey.left) hop(0);
    if (k == StageKey.right) hop(1);
  }
}
