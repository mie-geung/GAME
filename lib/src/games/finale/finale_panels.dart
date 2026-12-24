import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/format.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/game_colors.dart';
import '../../theme/game_text.dart';
import '../../widgets/pill_button.dart';
import 'finale_run.dart';
import 'finale_stage.dart';
import 'finale_text.dart';

/// 위 막대 아래: 진행 줄 일곱 칸과 안내 한 줄.
class FinaleHeader extends StatelessWidget {
  const FinaleHeader({
    super.key,
    required this.lap,
    required this.place,
    required this.dark,
    required this.line,
  });

  final int lap;

  /// 이번 바퀴에서 몇 번째인지(1~7). 마지막 판은 8.
  final int place;
  final bool dark;

  /// 안내 글. null이면 숨긴다.
  final ValueNotifier<String?> line;

  /// 위 막대까지 더한 높이(노는 곳이 이 아래에서 시작한다).
  static double heightOf(TextScaler scaler) =>
      48 + 6 + 2 + 9 + scaler.scale(17);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final on = dark ? GameColors.white : GameColors.ink;
    final off = dark ? GameColors.gray(100) : GameColors.gray(205);
    final done = place.clamp(1, finaleDoors);
    return Column(
      children: [
        const SizedBox(height: 6),
        Semantics(
          label: place > finaleDoors
              ? l.progressStageLast(lap)
              : l.finaleProgress(done, lap),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < finaleDoors; i++)
                Container(
                  width: 18,
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  color: i < done ? on : off,
                ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        ValueListenableBuilder(
          valueListenable: line,
          builder: (context, text, _) => text == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  // 좁은 화면에서는 말줄임 대신 조금 작아진다.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      key: const ValueKey('finale-line'),
                      style: GameText.hint.copyWith(
                        color: dark ? GameColors.nightSub : GameColors.gray(82),
                        fontFeatures: GameText.tabular,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// 잡혔을 때: 빨간 선 아래 어둠에 몇 번째였는지와 다시 하기.
class FinaleFailedPanel extends StatelessWidget {
  const FinaleFailedPanel({
    super.key,
    required this.run,
    required this.farthest,
    required this.onRetry,
    required this.onHome,
    this.onPick,
  });

  final FinaleRun run;

  /// 가장 멀리 간 곳(바퀴×10 + 스테이지). 없으면 숨긴다.
  final int? farthest;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  /// 고른 스테이지를 하던 중이면 다시 고르기.
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final far = farthest;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: GameColors.night,
        border: Border(top: BorderSide(color: GameColors.red, width: 3)),
      ),
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            48,
            0,
            48,
            MediaQuery.viewPaddingOf(context).bottom + 16,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: max(0, box.maxHeight - 24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: box.maxHeight * 0.13),
                Semantics(
                  header: true,
                  label: '${l.finaleCaught}. ${stageName(l, run.stage)}',
                  excludeSemantics: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      run.isLast ? l.finaleLast : '${run.place} / $finaleDoors',
                      style: GameText.finaleBig.copyWith(
                        color: GameColors.white,
                        fontSize: run.isLast ? 40 : 60,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  far == null ? '' : finaleFarthest(l, far),
                  style: GameText.small.copyWith(color: GameColors.nightSub),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: box.maxHeight * 0.12),
                PillButton(
                  key: const ValueKey('finale-retry'),
                  label: l.finaleRetry,
                  style: PillStyle.light,
                  onPressed: onRetry,
                ),
                const SizedBox(height: 8),
                if (onPick != null)
                  PillButton(
                    key: const ValueKey('finale-repick'),
                    label: l.finalePick,
                    style: PillStyle.lightText,
                    onPressed: onPick,
                  ),
                PillButton(
                  key: const ValueKey('finale-home'),
                  label: l.backToHome,
                  style: PillStyle.lightText,
                  onPressed: onHome,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 한 바퀴를 돌았을 때.
class FinaleLapPanel extends StatelessWidget {
  const FinaleLapPanel({
    super.key,
    required this.lap,
    required this.timeMs,
    required this.bestMs,
    required this.isNewBest,
    required this.onNext,
    required this.onHome,
  });

  final int lap;
  final int timeMs;
  final int bestMs;
  final bool isNewBest;
  final VoidCallback onNext;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final last = lap >= finaleLaps;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          48,
          box.maxHeight * 0.465,
          48,
          MediaQuery.viewPaddingOf(context).bottom + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l.finaleLapDone(lap),
                style: GameText.resultTitle,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(formatClock(timeMs), style: GameText.finaleBig),
            ),
            const SizedBox(height: 12),
            Text(
              isNewBest ? l.newBest : l.finaleBest(formatClock(bestMs)),
              style: GameText.small,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              last ? l.finaleAllDone : l.finaleNextRules(lap + 1),
              style: GameText.small,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: box.maxHeight * 0.045),
            PillButton(
              key: const ValueKey('finale-next'),
              label: last ? l.finalePick : l.finaleStartLap(lap + 1),
              onPressed: onNext,
            ),
            const SizedBox(height: 8),
            PillButton(
              key: const ValueKey('finale-home'),
              label: l.backToHome,
              style: PillStyle.text,
              onPressed: onHome,
            ),
          ],
        ),
      ),
    );
  }
}

/// 3바퀴를 끝낸 뒤: 원하는 바퀴의 스테이지를 골라서 하거나, 다음 바퀴로 간다.
class FinalePicker extends StatefulWidget {
  const FinalePicker({
    super.key,
    required this.laps,
    required this.nextLap,
    required this.initialLap,
    required this.onPick,
    required this.onStart,
  });

  /// 고를 수 있는 바퀴 수.
  final int laps;

  /// 아직 끝내지 않은 다음 바퀴. 다 끝냈으면 null.
  final int? nextLap;
  final int initialLap;
  final void Function(int lap, StageId stage) onPick;
  final ValueChanged<int> onStart;

  @override
  State<FinalePicker> createState() => _FinalePickerState();
}

class _FinalePickerState extends State<FinalePicker> {
  late int _lap = min(widget.initialLap, widget.laps);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final next = widget.nextLap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (var lap = 1; lap <= widget.laps; lap++)
                Expanded(
                  child: Semantics(
                    selected: lap == _lap,
                    child: TextButton(
                      key: ValueKey('finale-lap-$lap'),
                      onPressed: AppScope.withTap(
                        context,
                        () => setState(() => _lap = lap),
                      ),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        foregroundColor: lap == _lap
                            ? GameColors.white
                            : GameColors.nightSub,
                        textStyle: GameText.option,
                        shape: const RoundedRectangleBorder(),
                      ),
                      // 다섯 바퀴가 좁은 화면에 다 들어오게 줄인다.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l.finalePickLap(lap),
                          maxLines: 1,
                          style: lap == _lap
                              ? const TextStyle(
                                  decoration: TextDecoration.underline,
                                  decorationColor: GameColors.white,
                                  decorationThickness: 1.5,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
            children: [
              for (final id in StageId.values)
                InkWell(
                  key: ValueKey('finale-pick-${id.name}'),
                  onTap: AppScope.withTap(
                    context,
                    () => widget.onPick(_lap, id),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: MergeSemantics(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stageName(l, id),
                              style: GameText.rowName.copyWith(
                                color: GameColors.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              stageLapRule(l, id, _lap) ?? stageGuide(l, id),
                              style: GameText.small.copyWith(
                                color: GameColors.nightSub,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            32,
            0,
            32,
            MediaQuery.viewPaddingOf(context).bottom + 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (next != null) ...[
                PillButton(
                  key: const ValueKey('finale-next-lap'),
                  label: l.finaleStartLap(next),
                  style: PillStyle.light,
                  onPressed: () => widget.onStart(next),
                ),
                const SizedBox(height: 8),
              ],
              PillButton(
                key: const ValueKey('finale-from-start'),
                label: l.finaleFromStart,
                style: next == null ? PillStyle.light : PillStyle.lightText,
                onPressed: () => widget.onStart(1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
