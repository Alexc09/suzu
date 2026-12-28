package dev.musicplayer.music_player.playback

import android.content.Context
import android.media.AudioManager
import android.net.Uri
import android.os.SystemClock
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.sound.LoudnessSource
import dev.musicplayer.music_player.sound.SongLoudness
import dev.musicplayer.music_player.sound.SongLoudnessTracker
import dev.musicplayer.music_player.sound.SoundAudioProcessor
import dev.musicplayer.music_player.sound.SoundChainSpec
import dev.musicplayer.music_player.sound.SoundLevelTap
import dev.musicplayer.music_player.sound.SoundRenderersFactory
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * "Fade between songs" together with "Skip silence", as heard: the position leaps over a silent end
 * while the output still plays what it holds ahead.
 */
@RunWith(RobolectricTestRunner::class)
class SongFadeWithSkippedSilenceTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private var release: () -> Unit = {}

    @After
    fun tearDown() = release()

    /** What was heard, every 0.01 s, at the volume it had, as a share of the songs' own. */
    private fun play(isSkipOn: Boolean, silenceSeconds: Int, bufferMs: Long, speed: Float = 1f, fadeMs: Long = LONG_FADE_MS): List<Float> {
        val outputs = PacedAudioOutputs(context).apply { bufferUs = bufferMs * 1000 }
        val loudness = SongLoudnessTracker({ _, _ -> SongLoudness(-14.0, LoudnessSource.MEASURED) }, { null })
        val renderers = SoundRenderersFactory(context, SoundAudioProcessor(SoundChainSpec.UNCHANGED), loudness, SoundLevelTap()) { sink ->
            PacedDecodingSink(sink.apply { setAudioOutputProvider(outputs) }) { DECODE_SPEED }
        }
        val player = ExoPlayer.Builder(context, renderers).build()
        val store = PlaybackChoicesStore(context.getSharedPreferences("fade-test", Context.MODE_PRIVATE))
        runBlocking { store.save(PlaybackChoices(songFadeMs = fadeMs, isSkipSilenceOn = isSkipOn)) }
        val extras = PlaybackExtras(player, store, context.getSystemService(AudioManager::class.java)) {}
        release = {
            extras.release()
            player.release()
            release = {}
        }
        extras.start()
        player.playbackParameters = PlaybackParameters(speed)
        player.setMediaItems(
            listOf(wav("first.wav", MUSIC_SECONDS, silenceSeconds), wav("next.wav", MUSIC_SECONDS, 0))
                .map { MediaItem.fromUri(Uri.fromFile(it)) },
        )
        player.prepare()
        player.play()
        val start = SystemClock.elapsedRealtime()
        while (player.playbackState != Player.STATE_ENDED) {
            check(SystemClock.elapsedRealtime() - start < 120_000) { "Still at ${player.currentPosition} ms" }
            player.step(PacedAudioOutputs.BLOCK_MS.toLong())
        }
        release()
        return outputs.played.map { it / TONE }
    }

    private fun List<Float>.at(seconds: Double) = this[(seconds * 1000 / PacedAudioOutputs.BLOCK_MS).toInt()]

    /**
     * With as much sound held ahead as Media3 takes at least. The fade itself falls in the silence, as it does
     * without "Skip silence"; with 0.75 s held ahead the last 0.2 s of the music get softer.
     */
    @Test
    fun theMusicBeforeASkippedSilenceIsHeardInFull() {
        for (silence in listOf(4, 10)) {
            val heard = play(isSkipOn = true, silence, bufferMs = 250)
            val end = heard.indexOfFirst { it == 0f }
            assertEquals("silence $silence s", MUSIC_SECONDS * 100.0, end.toDouble(), 5.0)
            assertTrue("silence $silence s", heard.subList(end - 300, end - 1).min() > 0.95f)
        }
    }

    @Test
    fun withoutSilenceTheFadeIsTheSameWithTheSwitchOnAndOff() {
        for (speed in listOf(1f, 2f)) for (fadeMs in listOf(SHORT_FADE_MS, LONG_FADE_MS)) {
            val (off, on) = listOf(false, true).map { play(it, silenceSeconds = 0, bufferMs = 250, speed, fadeMs) }
            val change = MUSIC_SECONDS / speed.toDouble()
            for (offset in listOf(-2.0, -1.0, -0.5, -0.1, 0.1, 0.5, 1.0, 2.0)) {
                assertEquals("speed $speed, fade $fadeMs, $offset s", off.at(change + offset), on.at(change + offset), 0.05f)
            }
            // The look (0.02 s), the block and the last frame that set the volume (16 ms): 46 ms, at 2x 92 ms of a fade of 1 s.
            assertTrue("${on.at(change - 0.02)}", on.at(change - 0.02) < 0.1f)
        }
    }

    /** Mono, 16-bit: a square wave, which is as loud in every block, then silence. */
    private fun wav(name: String, musicSeconds: Int, silenceSeconds: Int): File {
        val dataSize = (musicSeconds + silenceSeconds) * RATE * 2
        val bytes = ByteBuffer.allocate(44 + dataSize).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + dataSize).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(RATE).putInt(RATE * 2).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(dataSize)
        val high = (TONE * 32_768).toInt()
        repeat(musicSeconds * RATE) { i -> bytes.putShort((if (i / 4 % 2 == 0) high else -high).toShort()) }
        return File(temp.root, name).apply { writeBytes(bytes.array()) }
    }

    private companion object {
        const val RATE = 8_000
        const val TONE = 0.5f
        const val MUSIC_SECONDS = 20
        const val DECODE_SPEED = 50.0
        const val SHORT_FADE_MS = 2_000L
        const val LONG_FADE_MS = 6_000L
    }
}
