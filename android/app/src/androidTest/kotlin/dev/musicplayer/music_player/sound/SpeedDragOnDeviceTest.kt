package dev.musicplayer.music_player.sound

import android.content.ComponentName
import android.content.ContentUris
import android.content.ContentValues
import android.net.Uri
import android.provider.MediaStore
import android.util.Log
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackParameters
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import androidx.test.platform.app.InstrumentationRegistry
import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.PlaybackChoicesStore
import dev.musicplayer.music_player.playback.PlaybackService
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.TimeUnit
import kotlin.math.PI
import kotlin.math.sin

/**
 * Dragging the speed slider while every effect is on, also around a song change. Each new speed
 * makes Media3 drain the audio steps to their end before it goes on, on the playback thread; a
 * step that never ends there freezes that thread for good (the play button then does nothing).
 * A frozen thread fails the test with its stack.
 */
class SpeedDragOnDeviceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val engine = SoundEngine.inThisProcess(context)
    private val before = engine.soundEffects()
    private val choices = PlaybackChoicesStore.inThisProcess(context)
    private val choicesBefore = choices.choices()
    private val songs = ArrayList<Uri>()
    private var controller: MediaController? = null

    @After
    fun cleanUp() {
        runCatching { onMain { controller?.run { stop(); clearMediaItems(); release() } } }
        engine.setSoundEffects(before)
        runBlocking { choices.save(choicesBefore) }
        songs.forEach { context.contentResolver.delete(it, null, null) }
    }

    @Test
    fun draggingTheSpeedWithEveryEffectOnNeverFreezesThePlayback() {
        val items = listOf(44_100 to 2, 48_000 to 2, 44_100 to 1, 48_000 to 2).mapIndexed { index, (rate, channels) ->
            val uri = addSong("made-up speed song ${index + 1}", rate, channels)
            songs.add(uri)
            val songId = 910_000L + index
            KnownSongs.inThisProcess.remember(songId, ContentUris.parseId(uri))
            MediaItem.Builder().setMediaId(songId.toString()).build()
        }
        val token = SessionToken(context, ComponentName(context, PlaybackService::class.java))
        val player = MediaController.Builder(context, token).setApplicationLooper(context.mainLooper).buildAsync().get(20, TimeUnit.SECONDS)
        controller = player
        // Skip silence is on in the last 15 s of each song (EdgeSilence), so it switches on and off here too.
        runBlocking { choices.save(choicesBefore.copy(isSkipSilenceOn = true)) }
        onMain { engine.setSoundEffects(SoundEffects(true, 60, ReverbRoom.HALL, 50, 50, 50, 50, 50, 50, 50, 50, 50, 50, emptyMap())) }
        onMain { player.setMediaItems(items); player.prepare(); player.play() }
        Thread.sleep(2_000)
        repeat(ROUNDS) { round ->
            if (round % 3 == 2) onMain { player.seekTo(maxOf(0L, player.duration - 5_000)) }
            // 1× up to 1.5× and down to 0.85× in steps of 0.05, as fast as a finger drags.
            val speeds = (20..30).map { it * 0.05f } + (30 downTo 17).map { it * 0.05f } + (17..20).map { it * 0.05f }
            speeds.forEach { speed ->
                onMain { player.playbackParameters = PlaybackParameters(speed) }
                Thread.sleep(10L + (round * 7 + (speed * 100).toInt()) % 50)
            }
            assertPlaybackThreadMoves("round ${round + 1}")
        }
    }

    /** The playback thread answers within a second (a frozen one never does). */
    private fun assertPlaybackThreadMoves(moment: String) {
        val positionBefore = onMain { controller!!.currentPosition to controller!!.currentMediaItemIndex }
        Thread.sleep(1_500)
        val positionAfter = onMain { controller!!.currentPosition to controller!!.currentMediaItemIndex }
        if (positionAfter != positionBefore) return
        Thread.sleep(3_000)
        val positionLater = onMain { controller!!.currentPosition to controller!!.currentMediaItemIndex }
        if (positionLater != positionBefore) return
        val stack = Thread.getAllStackTraces().entries.filter { it.key.name.startsWith("ExoPlayer:Playback") }
            .joinToString("\n") { (thread, frames) -> "${thread.name} ${thread.state}\n" + frames.joinToString("\n") { "    at $it" } }
        Log.e(TAG, "frozen $moment:\n$stack")
        throw AssertionError("playback froze $moment at $positionBefore:\n$stack")
    }

    private fun addSong(name: String, rate: Int, channels: Int): Uri {
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, "$name.wav")
            put(MediaStore.Audio.Media.MIME_TYPE, "audio/x-wav")
            put(MediaStore.Audio.Media.RELATIVE_PATH, "Music/music-test/")
        }
        val resolver = context.contentResolver
        val uri = checkNotNull(resolver.insert(MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), values))
        resolver.openOutputStream(uri)!!.use { it.write(wav(rate, channels)) }
        return uri
    }

    private fun wav(rate: Int, channels: Int): ByteArray {
        val dataBytes = SONG_SECONDS * rate * channels * 2
        val file = ByteBuffer.allocate(44 + dataBytes).order(ByteOrder.LITTLE_ENDIAN)
        file.put("RIFF".toByteArray()).putInt(36 + dataBytes).put("WAVEfmt ".toByteArray()).putInt(16)
        file.putShort(1).putShort(channels.toShort()).putInt(rate).putInt(rate * channels * 2).putShort((channels * 2).toShort()).putShort(16)
        file.put("data".toByteArray()).putInt(dataBytes)
        for (frame in 0 until SONG_SECONDS * rate) for (channel in 0 until channels) {
            // Quiet for the first second and the last four, as many songs are: silence skipping has work to do.
            val isQuiet = frame < rate || frame >= (SONG_SECONDS - 4) * rate
            file.putShort(if (isQuiet) 0 else (9_000 * sin(2 * PI * (220 + 110 * channel) * frame / rate)).toInt().toShort())
        }
        return file.array()
    }

    private fun <T> onMain(action: () -> T): T {
        var result: Result<T>? = null
        instrumentation.runOnMainSync { result = runCatching(action) }
        return result!!.getOrThrow()
    }

    private companion object {
        const val TAG = "SpeedDragTest"
        const val SONG_SECONDS = 12
        const val ROUNDS = 12
    }
}
