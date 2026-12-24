/// 마지막 게임의 스테이지 공통 틀(순수 Dart, 화면과 무관).
///
/// 모든 스테이지는 393×852 고정 세계에서 1/120초 고정 걸음으로 움직인다.
/// 화면 크기와 프레임 수가 달라도 같은 입력이면 같은 결과가 나온다.
library;

/// 세계 크기(Figma 화면과 같음).
const double worldW = 393;
const double worldH = 852;

/// 한 걸음(초).
const double stepSeconds = 1 / 120;

/// 바퀴 수.
const int finaleLaps = 5;

/// 처음 연습 시간(초). 이 동안은 잡히지 않는다.
const double graceSeconds = 5;

/// 스테이지. 순서가 곧 진행 순서다. 마지막 [last]는 바퀴 끝의 판.
enum StageId { blocks, sudoku, mines, merge, cards, omok, plane, last }

enum StageStatus { playing, cleared, failed }

/// 진동·소리로 알릴 일.
enum StageCue { tap, place, success, danger }

/// 키보드 입력.
enum StageKey { left, right, up, down, action }

/// 네 방향.
enum Dir {
  left(-1, 0),
  right(1, 0),
  up(0, -1),
  down(0, 1);

  const Dir(this.dx, this.dy);
  final int dx, dy;

  Dir get back => switch (this) {
    Dir.left => Dir.right,
    Dir.right => Dir.left,
    Dir.up => Dir.down,
    Dir.down => Dir.up,
  };

  static Dir of(double dx, double dy) =>
      dx.abs() > dy.abs() ? (dx < 0 ? left : right) : (dy < 0 ? up : down);

  static Dir? ofKey(StageKey key) => switch (key) {
    StageKey.left => left,
    StageKey.right => right,
    StageKey.up => up,
    StageKey.down => down,
    StageKey.action => null,
  };
}

/// 스테이지 하나.
abstract class FinaleStage {
  FinaleStage({required this.lap}) : assert(lap >= 1 && lap <= finaleLaps);

  /// 몇 바퀴째인지(1~[finaleLaps]). 규칙이 바퀴마다 하나씩 늘어난다.
  final int lap;

  StageId get id;

  /// 시간 흐름(두 번 연속 잡히면 조금 느리게).
  double pace = 1;

  /// 지금까지 흐른 시간(초).
  double time = 0;

  /// 잡힌 뒤에 흐른 시간. 떨어지던 것을 끝까지 떨어뜨리는 그림에만 쓴다.
  double after = 0;

  /// 잡힌 뒤에도 아직 움직이는 그림이 남았는지.
  bool get settling => false;

  StageStatus _status = StageStatus.playing;
  StageStatus get status => _status;
  bool get isPlaying => _status == StageStatus.playing;

  /// 연습 시간인지.
  bool get inGrace => time < graceSeconds;

  /// 문까지 얼마나 갔는지(0~1). 화면 읽기에 쓴다.
  double get progress;

  /// 주인공의 화면 높이. 잡혔을 때 이 근처를 보여 준다.
  double get focusY;

  /// 화면보다 큰 판에서 화면이 옮겨 간 만큼(세계 px). 판의 자리에서 빼면
  /// 화면 자리가 된다. 판이 화면에 다 들어오면 (0, 0).
  double camX = 0, camY = 0;

  /// 화면이 주인공을 부드럽게 따라가게 한다.
  void follow(double x, double y, double dt) {
    final k = clampD(6 * dt, 0, 1);
    camX = lerpD(camX, x, k);
    camY = lerpD(camY, y, k);
  }

  /// 화면보다 큰 판에서 문이 있는 판 위 자리. 화면 밖이면 가장자리에 알린다.
  (double, double)? get doorAt => null;

  /// 주인공의 판 위 자리(잔상용). 1인칭이면 null.
  (double, double)? get heroAt => null;

  /// 조금 전 주인공 자리 넷(앞이 가장 최근). 잔상을 그린다.
  final List<(double, double)> ghosts = [];
  double _ghostIn = 0;

  final List<StageCue> _cues = [];
  double _left = 0;

  /// 쌓인 알림을 꺼낸다.
  List<StageCue> takeCues() {
    if (_cues.isEmpty) return const [];
    final out = List.of(_cues);
    _cues.clear();
    return out;
  }

  void cue(StageCue c) => _cues.add(c);

  /// 화면이 함께 움직일 만큼(세계 px). 화면이 꺼내 쓴다.
  double _bumpX = 0, _bumpY = 0;

  /// 뛰고 내려앉고 부딪힌 순간: 화면을 ([dx], [dy])쪽으로 살짝 민다.
  void bump(double dx, double dy) {
    _bumpX += dx;
    _bumpY += dy;
  }

  (double, double) takeBump() {
    final out = (_bumpX, _bumpY);
    _bumpX = _bumpY = 0;
    return out;
  }

  void clear() {
    if (!isPlaying) return;
    _status = StageStatus.cleared;
    cue(StageCue.success);
  }

  /// 잡힘. 연습 시간에는 무시하고 false를 돌려준다.
  bool fail() {
    if (!isPlaying || inGrace) return false;
    _status = StageStatus.failed;
    cue(StageCue.danger);
    return true;
  }

  /// [seconds]만큼 흐르게 한다. 오래 멈췄다 와도 한 번에 0.1초까지만.
  void tick(double seconds) {
    if (!isPlaying || seconds <= 0 || !seconds.isFinite) return;
    final s = seconds > 0.1 ? 0.1 : seconds;
    _left += s;
    // 화면 한 장마다 걸음 수를 고르게 한다. 60번 화면은 늘 두 걸음, 120번은
    // 한 걸음. 남은 시간을 내림으로 세면 어떤 장은 한 걸음, 다음 장은 세
    // 걸음이 되어 뚝뚝 끊겨 보인다. 어긋남이 한 걸음을 넘을 때만 바로잡는다.
    var n = (s / stepSeconds).round();
    if ((_left - n * stepSeconds).abs() > stepSeconds) {
      n = (_left / stepSeconds).round();
    }
    // 느리게 할 때는 걸음 수가 아니라 한 걸음의 길이를 줄인다.
    final dt = stepSeconds * pace;
    for (; n > 0 && isPlaying; n--) {
      _left -= stepSeconds;
      time += dt;
      step(dt);
      _ghostIn -= dt;
      if (_ghostIn <= 0) {
        _ghostIn = 0.045;
        final at = heroAt;
        if (at != null) {
          ghosts.insert(0, at);
          if (ghosts.length > 4) ghosts.removeLast();
        }
      }
    }
  }

  /// 고정 걸음 한 번.
  void step(double dt);

  // ---- 입력(세계 좌표) ----

  void pointerDown(double px, double py) {}
  void pointerMove(double px, double py, double dx, double dy) {}
  void pointerUp(double px, double py) {}

  /// 손가락 둘을 번갈아 쓰는지. 그러면 나중에 누른 손가락을 따른다.
  bool get manyFingers => false;

  /// 이미 화면에 닿아 있던 손가락을 이어받는다(문이 돈 뒤, 다른 손가락을 뗀 뒤).
  void pointerResume(double px, double py) => pointerDown(px, py);

  /// 누름이 사라짐(시트가 열림 등).
  void pointerCancel() {}

  /// 짧게 누름.
  void tap(double px, double py) {}

  /// 한 방향으로 밀기.
  void swipe(Dir d) {}

  /// 키를 누르고 있을 때 되풀이할지(오목 겨누기).
  bool get keyRepeats => false;

  void keyDown(StageKey k) {}
  void keyUp(StageKey k) {}
}

double clampD(double v, double lo, double hi) =>
    v < lo ? lo : (v > hi ? hi : v);

double lerpD(double a, double b, double t) => a + (b - a) * t;

/// 목표로 최대 [by]만큼 다가간다.
double approach(double v, double target, double by) => v < target
    ? (v + by > target ? target : v + by)
    : (v - by < target ? target : v - by);
