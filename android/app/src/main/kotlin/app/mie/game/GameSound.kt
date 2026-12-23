package app.mie.game

import android.content.Context
import android.content.res.AssetFileDescriptor
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * 효과음(SoundPool)과 배경 음악(MediaPlayer). Dart의 DeviceSoundPlayer가 부른다.
 * 모든 일은 메인 스레드에서 하고, 오래 걸리는 준비는 안드로이드가 뒤에서 한다.
 * 사용자가 다른 앱으로 음악을 듣고 있으면 배경 음악은 틀지 않는다.
 */
class GameSound(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "app.mie.game/sound")
    private val handler = Handler(Looper.getMainLooper())

    private val pool =
        SoundPool.Builder()
            .setMaxStreams(8)
            .setAudioAttributes(attributes(AudioAttributes.CONTENT_TYPE_SONIFICATION))
            .build()
    private val effects = HashMap<String, Int>()

    private var tracks: List<String> = emptyList()
    private var trackIndex = 0
    private var volume = 0.3f
    private var music: MediaPlayer? = null
    private var musicReady = false
    private var musicWanted = false

    /** 지금 음악 크기(0~1). 서서히 바꾼다. */
    private var level = 0f
    private var fade: Runnable? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "prepare" -> prepare(call.argument<Map<String, String>>("sounds") ?: emptyMap())
            "play" ->
                call.argument<String>("name")?.let {
                    play(it, (call.argument<Double>("volume") ?: 1.0).toFloat())
                }
            "startMusic" ->
                startMusic(
                    call.argument<List<String>>("tracks") ?: emptyList(),
                    (call.argument<Double>("volume") ?: 0.3).toFloat(),
                )
            "pauseMusic" -> pauseMusic()
            "resumeMusic" -> resumeMusic()
            "stopMusic" -> stopMusic()
            else -> {
                result.notImplemented()
                return
            }
        }
        result.success(null)
    }

    fun release() {
        channel.setMethodCallHandler(null)
        musicWanted = false
        dropMusic()
        pool.release()
        effects.clear()
    }

    private fun attributes(type: Int) =
        AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(type)
            .build()

    /** 앱 안의 소리 파일을 연다. 못 열면 null(그 소리만 나지 않는다). */
    private fun open(asset: String): AssetFileDescriptor? =
        try {
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
            context.assets.openFd(key)
        } catch (e: java.io.IOException) {
            Log.w("GameSound", "소리 파일을 못 열었어요: $asset", e)
            null
        }

    // ---- 효과음 ----

    private fun prepare(sounds: Map<String, String>) {
        for ((name, asset) in sounds) {
            if (effects.containsKey(name)) continue
            open(asset)?.use { effects[name] = pool.load(it, 1) }
        }
    }

    private fun play(name: String, volume: Float) {
        val id = effects[name] ?: return
        pool.play(id, volume, volume, 1, 0, 1f)
    }

    // ---- 음악 ----

    private fun startMusic(newTracks: List<String>, newVolume: Float) {
        dropMusic()
        tracks = newTracks
        trackIndex = 0
        volume = newVolume
        musicWanted = true
        playTrack()
    }

    private fun playTrack() {
        if (!musicWanted || tracks.isEmpty() || otherMusicPlaying()) return
        val current = music
        if (current != null) {
            if (musicReady) {
                current.start()
                fadeTo(1f, 800)
            }
            return
        }
        val file = open(tracks[trackIndex]) ?: return
        val player = MediaPlayer()
        music = player
        musicReady = false
        level = 0f
        try {
            file.use {
                player.setAudioAttributes(attributes(AudioAttributes.CONTENT_TYPE_MUSIC))
                player.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
            player.isLooping = tracks.size == 1
            player.setVolume(0f, 0f)
            player.setOnPreparedListener {
                if (music !== player) return@setOnPreparedListener
                musicReady = true
                playTrack()
            }
            player.setOnCompletionListener {
                if (music !== player || tracks.isEmpty()) return@setOnCompletionListener
                dropMusic()
                trackIndex = (trackIndex + 1) % tracks.size
                playTrack()
            }
            player.setOnErrorListener { _, _, _ ->
                if (music === player) dropMusic()
                true
            }
            player.prepareAsync()
        } catch (e: Exception) {
            Log.w("GameSound", "음악을 틀지 못했어요", e)
            dropMusic()
        }
    }

    private fun pauseMusic() {
        musicWanted = false
        val player = music ?: return
        // 준비만 되고 아직 틀지 않은 음악은 멈출 것이 없다.
        if (musicReady && player.isPlaying) fadeTo(0f, 250) { player.pause() }
    }

    private fun resumeMusic() {
        musicWanted = true
        playTrack()
    }

    private fun stopMusic() {
        musicWanted = false
        tracks = emptyList()
        if (music == null) return
        if (musicReady) fadeTo(0f, 400) { dropMusic() } else dropMusic()
    }

    private fun dropMusic() {
        fade?.let(handler::removeCallbacks)
        fade = null
        music?.release()
        music = null
        musicReady = false
    }

    /** 음악 크기를 [ms] 동안 서서히 바꾸고 [done]을 부른다. 앞의 변화는 그만둔다. */
    private fun fadeTo(target: Float, ms: Int, done: () -> Unit = {}) {
        fade?.let(handler::removeCallbacks)
        val from = level
        val steps = maxOf(1, ms / FADE_STEP_MS)
        var step = 0
        val task =
            object : Runnable {
                override fun run() {
                    val player = music ?: return
                    step++
                    level = from + (target - from) * step / steps
                    player.setVolume(level * volume, level * volume)
                    if (step < steps) {
                        handler.postDelayed(this, FADE_STEP_MS.toLong())
                    } else {
                        fade = null
                        done()
                    }
                }
            }
        fade = task
        task.run()
    }

    /** 다른 앱이 음악을 틀고 있는지. 우리 소리는 USAGE_GAME이라 세지 않는다. */
    private fun otherMusicPlaying(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return audio.activePlaybackConfigurations.any {
            it.audioAttributes.usage == AudioAttributes.USAGE_MEDIA
        }
    }

    private companion object {
        const val FADE_STEP_MS = 40
    }
}
