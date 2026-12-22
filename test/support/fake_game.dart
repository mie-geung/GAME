import 'dart:async';

import 'package:game/src/core/app_scope.dart';
import 'package:game/src/core/difficulty.dart';
import 'package:game/src/core/game_clock.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/records.dart';
import 'package:game/src/core/save_store.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/widgets/game_scaffold.dart';
import 'package:game/src/widgets/result_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// 테스트용 가짜 게임. 버튼으로 '한 수'를 두고 '이기기'로 끝낸다.
/// 화면 글자는 테스트에서만 쓰므로 번역하지 않는다.
class FakeGames {
  /// 열린 게임 화면이 받은 시작 방법(테스트에서 확인).
  final List<GameLaunch> launches = [];

  /// onSave가 불린 횟수.
  int saveCalls = 0;

  /// true면 onSave가 예외를 던진다(저장 실패 흉내).
  bool failSave = false;

  /// GameScaffold.showInfo로 넘길 값.
  bool showInfo = true;

  /// GameScaffold.infoLeading으로 넘길 값.
  Widget? infoLeading;

  /// GameScaffold.infoBar로 넘길 값.
  Widget? infoBar;

  /// finishGame.showNewBest로 넘길 값.
  bool showNewBest = true;

  /// 난이도 있는 가짜 게임(스도쿠 자리).
  late final GameInfo withDifficulty = _info(GameId.sudoku);

  /// 난이도 없는 가짜 게임(블록 내리기 자리).
  late final GameInfo plain = _info(GameId.blocks);

  List<GameInfo> get both => [withDifficulty, plain];

  GameInfo _info(GameId id) {
    final base = findGame(gameRegistry, id)!;
    return GameInfo(
      id: id,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      difficultyHint: base.difficultyHint,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) {
        launches.add(launch);
        return FakeGamePage(games: this, id: id, launch: launch);
      },
    );
  }
}

class FakeGamePage extends StatefulWidget {
  const FakeGamePage({
    super.key,
    required this.games,
    required this.id,
    required this.launch,
  });

  final FakeGames games;
  final GameId id;
  final GameLaunch launch;

  @override
  State<FakeGamePage> createState() => FakeGamePageState();
}

class FakeGamePageState extends State<FakeGamePage> {
  late GameClock clock;
  Difficulty? difficulty;
  int moves = 0;
  bool isOver = false;
  bool? lastPaused;

  @override
  void initState() {
    super.initState();
    switch (widget.launch) {
      case NewGame(:final difficulty):
        _reset(difficulty);
      case ResumeGame(:final save):
        final m = save.state['moves'];
        difficulty = save.difficulty;
        moves = m is int ? m : 0;
        clock = GameClock(initialMs: save.elapsedMs)..start();
    }
  }

  void _reset(Difficulty? d) {
    difficulty = d;
    moves = 0;
    isOver = false;
    clock = GameClock()..start();
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  Future<void> save() async {
    widget.games.saveCalls++;
    if (widget.games.failSave) throw StateError('저장 실패 흉내');
    await AppScope.of(context).saves.save(
      SavedGame(
        game: widget.id,
        difficulty: difficulty,
        elapsedMs: clock.elapsedMs,
        progress: SaveProgress(ProgressKind.moves, moves),
        state: {'moves': moves},
      ),
    );
  }

  Future<void> _win() async {
    setState(() => isOver = true);
    final choice = await finishGame(
      context,
      clock: clock,
      result: GameResult(
        game: widget.id,
        difficulty: difficulty,
        outcome: GameOutcome.won,
        elapsedMs: clock.elapsedMs,
      ),
      title: 'Won',
      headline: '00:42',
      showNewBest: widget.games.showNewBest,
    );
    if (!mounted) return;
    if (choice.action == ResultAction.home) {
      Navigator.of(context).pop();
    } else {
      final old = clock;
      setState(() => _reset(choice.difficulty));
      old.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = AppScope.of(context).gameOf(widget.id);
    return GameScaffold(
      game: game,
      clock: clock,
      infoLeft: difficulty?.name ?? 'score $moves',
      difficulty: difficulty,
      isOver: isOver,
      onSave: save,
      onPausedChanged: (p) => lastPaused = p,
      showInfo: widget.games.showInfo,
      infoLeading: widget.games.infoLeading,
      infoBar: widget.games.infoBar,
      onNewGame: (d) {
        final old = clock;
        setState(() => _reset(d));
        old.dispose();
      },
      hint: 'fake hint',
      board: Expanded(
        child: Column(
          children: [
            Text('moves $moves', key: const ValueKey('fake-moves')),
            TextButton(
              key: const ValueKey('fake-move'),
              onPressed: () async {
                setState(() => moves++);
                await save();
              },
              child: const Text('move'),
            ),
            TextButton(
              key: const ValueKey('fake-win'),
              onPressed: () => unawaited(_win()),
              child: const Text('win'),
            ),
          ],
        ),
      ),
    );
  }
}
