import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import 'merge_engine.dart';

/// 판 한 변([side])에서 여백·간격·타일 크기(Figma 13: 360에서 9/9/78.75).
({double pad, double gap, double tile}) mergeGeometry(double side) {
  final pad = side * 9 / 360;
  final gap = side * 9 / 360;
  final tile = max(0.0, (side - 2 * pad - (MergeEngine.size - 1) * gap) / 4);
  return (pad: pad, gap: gap, tile: tile);
}

/// 점수·최고 카드 높이(글자 크기를 따른다).
double mergeCardHeight(TextScaler scaler) =>
    max(64, scaler.scale(14) + scaler.scale(24) + 24);

/// 점수·최고 카드 두 개(Figma 13).
class MergeScoreCards extends StatelessWidget {
  const MergeScoreCards({super.key, required this.cards, required this.height});

  /// (이름, 값 글자) 두 개.
  final List<(String, String)> cards;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          for (var k = 0; k < cards.length; k++) ...[
            if (k > 0) const SizedBox(width: 12),
            Expanded(
              child: MergeSemantics(
                child: Container(
                  key: ValueKey('merge-card-$k'),
                  padding: const EdgeInsets.fromLTRB(15.5, 10, 12, 8),
                  decoration: BoxDecoration(
                    color: GameColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cards[k].$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: GameText.family,
                          fontSize: 12,
                          height: 15 / 12,
                          color: GameColors.sub,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            cards[k].$2,
                            maxLines: 1,
                            style: const TextStyle(
                              fontFamily: GameText.family,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              height: 24 / 20,
                              color: GameColors.ink,
                              fontFeatures: GameText.tabular,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 한 수의 애니메이션 정보.
class MergeAnimation {
  const MergeAnimation({required this.move, required this.oldValues});

  final MergeMove move;

  /// 수 전의 타일 id → 값.
  final Map<int, int> oldValues;
}

/// 판 위 타일 하나를 그리는 값.
typedef _Drawn = ({Object key, double x, double y, int value, double scale});

/// 숫자 판(Figma 13). [animation]과 [t](0~1)를 주면 그 순간을 그린다.
///
/// 0~150ms(t 0~0.6): 옛 타일이 미끄러진다. 150~250ms: 합친 타일이 1→1.12→1,
/// 새 타일이 0→1로 커진다.
class MergeBoard extends StatelessWidget {
  const MergeBoard({
    super.key,
    required this.engine,
    required this.side,
    this.animation,
    this.t = 1,
  });

  final MergeEngine engine;
  final double side;
  final MergeAnimation? animation;
  final double t;

  static const double slideEnd = 150 / 250;

  @override
  Widget build(BuildContext context) {
    final geo = mergeGeometry(side);
    Offset at(int i) => Offset(
      geo.pad + (i % MergeEngine.size) * (geo.tile + geo.gap),
      geo.pad + (i ~/ MergeEngine.size) * (geo.tile + geo.gap),
    );
    final drawn = <_Drawn>[];
    final anim = animation;
    if (anim != null && t < slideEnd) {
      final p = Curves.easeOutCubic.transform(t / slideEnd);
      for (final s in anim.move.slides) {
        final o = Offset.lerp(at(s.from), at(s.to), p)!;
        drawn.add((
          key: s.id,
          x: o.dx,
          y: o.dy,
          value: anim.oldValues[s.id] ?? 0,
          scale: 1,
        ));
      }
    } else {
      final q = anim == null ? 1.0 : ((t - slideEnd) / (1 - slideEnd));
      final mergedIds = {for (final m in anim?.move.merged ?? const []) m.id};
      final spawnId = anim?.move.spawned?.id;
      for (var i = 0; i < MergeEngine.cells; i++) {
        final tile = engine.tileAt(i);
        if (tile == null) continue;
        var scale = 1.0;
        if (anim != null && q < 1) {
          if (mergedIds.contains(tile.id)) {
            scale = 1 + 0.12 * (q < 0.5 ? q * 2 : (1 - q) * 2);
          } else if (tile.id == spawnId) {
            scale = Curves.easeOutCubic.transform(q.clamp(0.0, 1.0));
          }
        }
        final o = at(i);
        drawn.add((
          key: tile.id,
          x: o.dx,
          y: o.dy,
          value: tile.value,
          scale: scale,
        ));
      }
    }
    final radius = BorderRadius.circular(geo.tile * 8 / 78.75);
    return RepaintBoundary(
      child: Container(
        key: const ValueKey('merge-board'),
        width: side,
        height: side,
        decoration: BoxDecoration(
          color: GameColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ExcludeSemantics(
          child: MediaQuery.withNoTextScaling(
            child: Stack(
              children: [
                for (var i = 0; i < MergeEngine.cells; i++)
                  Positioned(
                    left: at(i).dx,
                    top: at(i).dy,
                    width: geo.tile,
                    height: geo.tile,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: GameColors.mergeSlot,
                        borderRadius: radius,
                      ),
                    ),
                  ),
                for (final d in drawn)
                  Positioned(
                    key: ValueKey('merge-tile-${d.key}'),
                    left: d.x,
                    top: d.y,
                    width: geo.tile,
                    height: geo.tile,
                    child: Transform.scale(
                      scale: d.scale,
                      child: MergeTileView(
                        value: d.value,
                        size: geo.tile,
                        radius: radius,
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

/// 타일 하나(회색 단계 + 숫자).
class MergeTileView extends StatelessWidget {
  const MergeTileView({
    super.key,
    required this.value,
    required this.size,
    required this.radius,
  });

  final int value;
  final double size;
  final BorderRadius radius;

  /// 자리 수에 따른 글자 크기(78.75 타일 기준).
  static double fontSizeFor(int value, double size) {
    final digits = '$value'.length;
    final base = digits <= 2
        ? 30.0
        : digits == 3
        ? 26.0
        : digits == 4
        ? 22.0
        : 18.0;
    return base * size / 78.75;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: GameColors.mergeTile(value),
        borderRadius: radius,
        border: value <= 2 ? Border.all(color: GameColors.divider) : null,
      ),
      child: Text(
        '$value',
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontFamily: GameText.family,
          fontSize: fontSizeFor(value, size),
          fontWeight: FontWeight.w600,
          height: 1,
          color: GameColors.mergeTileText(value),
          fontFeatures: GameText.tabular,
        ),
      ),
    );
  }
}
