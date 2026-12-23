import 'package:flutter/gestures.dart' show DeviceGestureSettings, kTouchSlop;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../core/screen_kick.dart';

/// [ImpactBox]를 미는 손잡이. 화면이 갖고 있다가 부딪힐 때 [hit]을 부른다.
class Impact extends ChangeNotifier {
  final ScreenKick kick = ScreenKick(most: 9);

  /// 판을 ([dx], [dy])px만큼 밀었다 돌아오게 한다.
  void hit(double dx, double dy) {
    kick.push(dx, dy);
    notifyListeners();
  }
}

/// 놓기·부딪힘에 맞춰 안의 판이 살짝 밀렸다 돌아오는 상자.
///
/// 움직이는 동안에만 프레임을 쓰고, 누르는 자리는 바뀌지 않는다.
/// '동작 줄이기'가 켜져 있으면 움직이지 않는다.
class ImpactBox extends StatefulWidget {
  const ImpactBox({super.key, required this.impact, required this.child});

  final Impact impact;
  final Widget child;

  @override
  State<ImpactBox> createState() => _ImpactBoxState();
}

class _ImpactBoxState extends State<ImpactBox>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<Offset> _at = ValueNotifier(Offset.zero);
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    widget.impact.addListener(_hit);
  }

  @override
  void didUpdateWidget(ImpactBox old) {
    super.didUpdateWidget(old);
    if (old.impact == widget.impact) return;
    old.impact.removeListener(_hit);
    widget.impact.addListener(_hit);
  }

  @override
  void dispose() {
    widget.impact.removeListener(_hit);
    _ticker.dispose();
    _at.dispose();
    super.dispose();
  }

  void _hit() {
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.impact.kick.stop();
      return;
    }
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final kick = widget.impact.kick
      ..advance((elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    _at.value = Offset(kick.x, kick.y);
    if (!kick.moving) _ticker.stop();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _at,
    builder: (context, at, child) =>
        Transform.translate(offset: at, transformHitTests: false, child: child),
    child: widget.child,
  );
}

class _QuickPan extends DeviceGestureSettings {
  const _QuickPan();

  @override
  double? get panSlop => kTouchSlop;
}

/// 판 끌기를 더 빨리 알아챈다.
///
/// 기본값은 손가락이 36px 움직여야 끌기로 보기 때문에 반응이 늦다.
/// 이 안에서는 18px이면 끌기가 시작된다. 누르기로 봐 주는 흔들림도 18px까지라
/// 조금 흔들린 누르기는 그대로 누르기다.
class QuickDrag extends StatelessWidget {
  const QuickDrag({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(gestureSettings: const _QuickPan()),
    child: child,
  );
}

/// 나타날 때 [from]배에서 제 크기로 톡 커지는 것(놓인 숫자·깃발).
/// 처음 화면을 열 때는 [animate]를 false로 준다.
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    required this.child,
    this.from = 0.6,
    this.animate = true,
  });

  final Widget child;
  final double from;
  final bool animate;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(
      begin: animate && !MediaQuery.disableAnimationsOf(context) ? from : 1,
      end: 1,
    ),
    duration: const Duration(milliseconds: 170),
    curve: Curves.easeOutBack,
    builder: (context, v, child) => Transform.scale(scale: v, child: child),
    child: child,
  );
}
