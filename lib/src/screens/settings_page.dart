import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/format.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import '../theme/game_text.dart';
import '../widgets/game_scaffold.dart' show BarIconButton;

/// 02 기록과 설정: 게임별 기록, 소리·진동, 기록 지우기, 안내 문구, 버전.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final games = scope.enabledGames;
    return Scaffold(
      backgroundColor: GameColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 48,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 56),
                      child: Center(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l.settingsTitle,
                            style: GameText.barTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 4,
                    top: 0,
                    bottom: 0,
                    child: BarIconButton(
                      icon: Icons.arrow_back_ios_new,
                      iconSize: 20,
                      tooltip: l.back,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                children: [
                  _SectionLabel(l.recordsSection),
                  const SizedBox(height: 7),
                  ListenableBuilder(
                    listenable: scope.records,
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (games.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Text(l.homeEmpty, style: GameText.small),
                          ),
                        for (final g in games)
                          _RecordRow(
                            name: g.name(l),
                            summary: g.recordSummary(l, scope.records.of(g.id)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SectionLabel(l.settingsSection),
                  const SizedBox(height: 8),
                  ListenableBuilder(
                    listenable: scope.settings,
                    builder: (context, _) => Column(
                      children: [
                        _SwitchRow(
                          label: l.sound,
                          value: scope.settings.sound,
                          onChanged: (v) =>
                              unawaited(scope.settings.setSound(v)),
                        ),
                        _SwitchRow(
                          label: l.music,
                          value: scope.settings.music,
                          onChanged: (v) =>
                              unawaited(scope.settings.setMusic(v)),
                        ),
                        _SwitchRow(
                          label: l.haptics,
                          value: scope.settings.haptics,
                          onChanged: (v) =>
                              unawaited(scope.settings.setHaptics(v)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const ValueKey('clear-records'),
                      onPressed: AppScope.withTap(
                        context,
                        () => unawaited(_confirmClear(context)),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: GameColors.red,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 48),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        alignment: Alignment.centerLeft,
                        textStyle: GameText.rowLabel,
                      ),
                      child: Text(l.clearRecords),
                    ),
                  ),
                  const SizedBox(height: 29),
                  Text(l.privacyNote, style: GameText.small),
                  const SizedBox(height: 8),
                  Text(l.soundCredits, style: GameText.small),
                  const SizedBox(height: 16),
                  FutureBuilder<String>(
                    future: scope.version,
                    builder: (context, snap) => Text(
                      snap.hasData
                          ? l.versionLine(shortVersion(snap.data!))
                          : '',
                      style: GameText.version,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final scope = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: GameColors.scrim,
      builder: (context) {
        final l = AppLocalizations.of(context);
        return AlertDialog(
          backgroundColor: GameColors.white,
          surfaceTintColor: GameColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(l.clearRecordsConfirmTitle, style: GameText.sheetTitle),
          content: Text(l.clearRecordsConfirmBody, style: GameText.sheetBody),
          actions: [
            TextButton(
              onPressed: AppScope.withTap(
                context,
                () => Navigator.of(context).pop(false),
              ),
              style: TextButton.styleFrom(foregroundColor: GameColors.ink),
              child: Text(l.cancel),
            ),
            TextButton(
              onPressed: AppScope.withTap(
                context,
                () => Navigator.of(context).pop(true),
              ),
              style: TextButton.styleFrom(foregroundColor: GameColors.red),
              child: Text(l.clearRecordsConfirmAction),
            ),
          ],
        );
      },
    );
    if (ok == true) await scope.records.clearAll();
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(text, style: GameText.section));
}

/// 기록 한 줄: 게임 이름 + 요약, 아래 나눔선.
class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.name, required this.summary});

  final String name;
  final String summary;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.only(top: 11, bottom: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: GameColors.divider)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: GameText.rowName),
            const SizedBox(height: 5),
            Text(
              summary,
              style: GameText.small.copyWith(fontFeatures: GameText.tabular),
            ),
          ],
        ),
      ),
    );
  }
}

/// 스위치 한 줄. 줄 전체를 누를 수 있다.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        child: InkWell(
          onTap: () {
            // 바꾼 뒤에 낸다. 효과음을 켜면 바로 들리고, 끄면 조용하다.
            onChanged(!value);
            AppScope.of(context).feedback.tap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: GameColors.divider)),
            ),
            child: Row(
              children: [
                Expanded(child: Text(label, style: GameText.rowLabel)),
                ExcludeSemantics(child: GameSwitch(value: value)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma와 같은 스위치(51×31, 손잡이 27). 켜짐 = 먹색 트랙.
class GameSwitch extends StatelessWidget {
  const GameSwitch({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 250);
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: 51,
      height: 31,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: value ? GameColors.ink : GameColors.border,
        borderRadius: BorderRadius.circular(15.5),
      ),
      child: AnimatedAlign(
        duration: duration,
        curve: Curves.easeOutCubic,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 27,
          height: 27,
          decoration: const BoxDecoration(
            color: GameColors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
