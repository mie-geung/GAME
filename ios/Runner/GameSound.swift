import AVFoundation
import Flutter

/// 효과음과 배경 음악. Dart의 DeviceSoundPlayer가 부른다.
///
/// - 무음 스위치를 켜면 소리가 나지 않는다(ambient).
/// - 다른 앱의 음악을 끊지 않는다. 듣던 음악이 있으면 배경 음악은 틀지 않는다.
/// - 소리 준비가 화면을 멈추지 않게 모든 일을 따로 된 줄(queue)에서 한다.
final class GameSound: NSObject, AVAudioPlayerDelegate {
  private static var shared: GameSound?

  private let registrar: FlutterPluginRegistrar
  private let queue = DispatchQueue(label: "app.mie.game.sound", qos: .userInteractive)

  /// 효과음 이름 → 같은 소리를 겹쳐 내기 위한 재생기들.
  private var effects: [String: [AVAudioPlayer]] = [:]
  private var effectAssets: [String: String] = [:]
  private static let maxOverlap = 4

  private var tracks: [String] = []
  private var trackIndex = 0
  private var volume: Float = 0.3
  private var music: AVAudioPlayer?
  /// 음악을 틀고 있어야 하는지.
  private var musicWanted = false
  /// 작아지며 멈추는 중에 다시 틀면 앞의 멈춤을 무시하기 위한 번호.
  private var musicTurn = 0

  static func register(with registrar: FlutterPluginRegistrar) {
    let sound = GameSound(registrar: registrar)
    shared = sound
    let channel = FlutterMethodChannel(
      name: "app.mie.game/sound", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak sound] call, result in
      sound?.handle(call, result: result)
    }
    NotificationCenter.default.addObserver(
      sound, selector: #selector(mediaServicesReset),
      name: AVAudioSession.mediaServicesWereResetNotification, object: nil)
    NotificationCenter.default.addObserver(
      sound, selector: #selector(interrupted),
      name: AVAudioSession.interruptionNotification, object: nil)
  }

  private init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    super.init()
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "prepare":
      let sounds = args["sounds"] as? [String: String] ?? [:]
      queue.async { self.prepare(sounds) }
    case "play":
      guard let name = args["name"] as? String else { break }
      let volume = (args["volume"] as? NSNumber)?.floatValue ?? 1
      queue.async { self.play(name, volume: volume) }
    case "startMusic":
      let tracks = args["tracks"] as? [String] ?? []
      let volume = (args["volume"] as? NSNumber)?.floatValue ?? 0.3
      queue.async { self.startMusic(tracks, volume: volume) }
    case "pauseMusic":
      queue.async { self.pauseMusic() }
    case "resumeMusic":
      queue.async { self.resumeMusic() }
    case "stopMusic":
      queue.async { self.stopMusic() }
    default:
      result(FlutterMethodNotImplemented)
      return
    }
    result(nil)
  }

  // MARK: - 아래는 모두 queue에서만 부른다

  private func makePlayer(_ asset: String) -> AVAudioPlayer? {
    let key = registrar.lookupKey(forAsset: asset)
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else { return nil }
    return try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
  }

  private func prepare(_ sounds: [String: String]) {
    try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
    effectAssets = sounds
    effects = [:]
    for (name, asset) in sounds {
      guard let player = makePlayer(asset) else { continue }
      player.prepareToPlay()
      effects[name] = [player]
    }
  }

  private func play(_ name: String, volume: Float) {
    guard let players = effects[name], let first = players.first else { return }
    let player: AVAudioPlayer
    if let free = players.first(where: { !$0.isPlaying }) {
      player = free
    } else if players.count < GameSound.maxOverlap, let asset = effectAssets[name],
      let extra = makePlayer(asset)
    {
      effects[name]?.append(extra)
      player = extra
    } else {
      player = first
    }
    player.volume = volume
    player.currentTime = 0
    player.play()
  }

  private func startMusic(_ newTracks: [String], volume newVolume: Float) {
    dropMusic()
    tracks = newTracks
    trackIndex = 0
    volume = newVolume
    musicWanted = true
    playTrack()
  }

  private func playTrack() {
    // 사용자가 다른 앱으로 음악을 듣고 있으면 그대로 둔다.
    guard musicWanted, !tracks.isEmpty,
      !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
    else { return }
    if music == nil {
      guard let player = makePlayer(tracks[trackIndex]) else { return }
      player.numberOfLoops = tracks.count == 1 ? -1 : 0
      player.delegate = self
      player.volume = 0
      music = player
    }
    musicTurn += 1
    music?.play()
    music?.setVolume(volume, fadeDuration: 0.8)
    watchEnd()
  }

  /// 곡이 끝났다는 알림이 오지 않아도 다음 곡으로 넘어가게, 끝날 때쯤 한 번 더 본다.
  private func watchEnd() {
    guard tracks.count > 1, let player = music else { return }
    let turn = musicTurn
    let left = max(0, player.duration - player.currentTime)
    queue.asyncAfter(deadline: .now() + left + 1) {
      guard self.musicTurn == turn, !player.isPlaying else { return }
      self.nextTrack(after: player)
    }
  }

  /// [player]가 지금 곡이면 다음 곡을 튼다. 두 번 불려도 한 번만 넘어간다.
  private func nextTrack(after player: AVAudioPlayer) {
    guard player === music, !tracks.isEmpty else { return }
    music = nil
    trackIndex = (trackIndex + 1) % tracks.count
    playTrack()
  }

  private func pauseMusic() {
    musicWanted = false
    guard let player = music else { return }
    musicTurn += 1
    let turn = musicTurn
    player.setVolume(0, fadeDuration: 0.25)
    queue.asyncAfter(deadline: .now() + 0.3) {
      if self.musicTurn == turn { player.pause() }
    }
  }

  private func resumeMusic() {
    musicWanted = true
    playTrack()
  }

  private func stopMusic() {
    musicWanted = false
    tracks = []
    guard let player = music else { return }
    music = nil
    player.delegate = nil
    player.setVolume(0, fadeDuration: 0.4)
    queue.asyncAfter(deadline: .now() + 0.45) { player.stop() }
  }

  private func dropMusic() {
    music?.delegate = nil
    music?.stop()
    music = nil
  }

  // MARK: - 알림

  /// 한 곡이 끝나면 다음 곡.
  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    queue.async { self.nextTrack(after: player) }
  }

  /// 전화나 알람이 소리를 끊었다가 끝나면 음악을 다시 튼다.
  @objc private func interrupted(_ note: Notification) {
    guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
      AVAudioSession.InterruptionType(rawValue: raw) == .ended
    else { return }
    queue.async { self.playTrack() }
  }

  /// iOS의 소리 기능이 다시 켜지면 재생기를 모두 새로 만든다.
  @objc private func mediaServicesReset() {
    queue.async {
      self.prepare(self.effectAssets)
      self.dropMusic()
      self.playTrack()
    }
  }
}
