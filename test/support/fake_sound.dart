import 'package:game/src/core/sound.dart';

/// 낸 소리와 음악 명령을 적어 두는 가짜.
class FakeSoundPlayer implements SoundPlayer {
  final List<Sfx> played = [];
  final List<String> music = [];
  final List<List<Track>> started = [];
  int prepared = 0;

  /// 마지막 음악 명령까지 했을 때 음악이 나고 있는지.
  bool get isPlaying =>
      music.isNotEmpty && (music.last == 'start' || music.last == 'resume');

  /// 지금까지 낸 효과음을 꺼내고 비운다.
  List<Sfx> take() {
    final out = [...played];
    played.clear();
    return out;
  }

  @override
  void prepare() => prepared++;

  @override
  void play(Sfx sfx) => played.add(sfx);

  @override
  void startMusic(List<Track> tracks) {
    started.add(tracks);
    music.add('start');
  }

  @override
  void pauseMusic() => music.add('pause');

  @override
  void resumeMusic() => music.add('resume');

  @override
  void stopMusic() => music.add('stop');
}
