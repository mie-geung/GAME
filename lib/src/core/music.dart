import 'package:flutter/widgets.dart';

import 'game_id.dart';
import 'settings.dart';
import 'sound.dart';

/// 게임마다 어울리는 배경 음악을 틀고 멈춘다.
///
/// 게임 화면이 [enter]·[leave]를 부른다. 음악 설정이 꺼졌거나, 멈춤 시트가
/// 열렸거나([held]), 앱이 가려지면 그친다. 첫 화면에는 음악이 없다.
class GameMusic {
  GameMusic(this._settings, this._player, {int firstQuiet = 0})
    : _quietTurn = firstQuiet {
    _settings.addListener(_update);
    _lifecycle = AppLifecycleListener(
      onInactive: () => _setHidden(true),
      onResume: () => _setHidden(false),
    );
  }

  final GameSettings _settings;
  final SoundPlayer _player;
  late final AppLifecycleListener _lifecycle;

  /// 조용한 게임에서 번갈아 트는 두 곡(사용자 선택).
  static const quiet = [Track.contemplation, Track.novemberSnow];

  /// 다음에 조용한 게임을 열면 [quiet]의 몇 번째 곡부터 틀지.
  int _quietTurn;

  Object? _owner;
  List<Track> _tracks = const [];
  bool _held = false;
  bool _hidden = false;
  bool _started = false;
  bool _playing = false;

  /// 게임 화면이 열림. [owner]는 그 화면(늦게 닫히는 옛 화면과 구별한다).
  void enter(Object owner, GameId game) {
    if (_started) _player.stopMusic();
    _started = _playing = _held = false;
    _owner = owner;
    _tracks = _tracksOf(game);
    _update();
  }

  /// 게임 화면이 닫힘.
  void leave(Object owner) {
    if (!identical(owner, _owner)) return;
    _owner = null;
    _held = false;
    if (_started) _player.stopMusic();
    _started = _playing = false;
  }

  /// 멈춤 시트가 열려 있는 동안 true.
  void hold(Object owner, bool value) {
    if (!identical(owner, _owner)) return;
    _held = value;
    _update();
  }

  List<Track> _tracksOf(GameId game) {
    switch (game) {
      case GameId.shooter:
        return const [Track.outThere];
      case GameId.finale:
        return const [Track.chase];
      case GameId.sudoku ||
          GameId.blocks ||
          GameId.mines ||
          GameId.merge ||
          GameId.solitaire ||
          GameId.omok:
        final k = _quietTurn++ % quiet.length;
        return [...quiet.skip(k), ...quiet.take(k)];
    }
  }

  void _setHidden(bool value) {
    _hidden = value;
    _update();
  }

  void _update() {
    final want = _owner != null && _settings.music && !_held && !_hidden;
    if (want == _playing) return;
    _playing = want;
    if (!want) {
      _player.pauseMusic();
    } else if (_started) {
      _player.resumeMusic();
    } else {
      _started = true;
      _player.startMusic(_tracks);
    }
  }

  void dispose() {
    _settings.removeListener(_update);
    _lifecycle.dispose();
    if (_started) _player.stopMusic();
  }
}
