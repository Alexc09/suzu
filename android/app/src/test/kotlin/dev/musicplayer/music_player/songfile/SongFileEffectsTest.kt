package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.songfile.SongFileSounds.songOf
import dev.musicplayer.music_player.songfile.SongFileSounds.stereoSong
import dev.musicplayer.music_player.sound.EffectTargets
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.TimeUnit

/** The effects in a saved song are those of the player: the same steps, in the same order, with the same settings. */
class SongFileEffectsTest {
    private val song = stereoSong(3.0)
    private val engine = EchoEngine()

    private fun save(sound: SongFileSound, source: SongSoundSource = songOf(song)): CollectingSink {
        val sink = CollectingSink()
        SongFilePipeline(sound) { engine }.run(source, sink)
        return sink
    }

    /** The song part of the file is what the player plays, bit for bit. */
    private fun assertAsInPlayer(sound: SongFileSound) {
        val playerEngine = EchoEngine()
        val heard = playerSound(song, sound, playerEngine)
        val saved = save(sound).samples
        assertFalse("the effect must be heard", heard.contentEquals(song))
        assertTrue("${saved.size} samples saved, ${heard.size} heard", saved.size >= heard.size)
        assertArrayEquals(heard, saved.copyOf(heard.size), 0f)
        assertEquals(playerEngine.targets, engine.targets)
    }

    @Test
    fun `effects without a tail are as in the player`() =
        assertAsInPlayer(SongFileSound(EffectTargets(vocals = 0.5f, width = 0.6f), PlaybackParameters.DEFAULT, bpm = null))

    @Test
    fun `echoes with another speed and pitch are as in the player, on the song's beat`() {
        assertAsInPlayer(SongFileSound(EffectTargets(reverb = 0.2f, vocals = 0.3f), PlaybackParameters(0.8f, 0.8f), bpm = 100.0))
        assertEquals(60f / 100 / 0.8f, engine.targets.last().beatSeconds, 1e-6f)
    }

    @Test
    fun `8D makes two channels of one, and the encoder is told so`() {
        val mono = FloatArray(44_100) { if (it % 100 < 50) 0.3f else -0.3f }
        val sound = SongFileSound(EffectTargets(eightD = 1f), PlaybackParameters.DEFAULT, bpm = null)
        val sink = save(sound, songOf(mono, channels = 1))
        assertEquals(2, sink.channels)
        assertArrayEquals(FloatArray(mono.size * 2) { mono[it / 2] }, sink.samples, 0f)
    }

    @Test
    fun `the effects are freed, also after a failure`() {
        val sound = SongFileSound(EffectTargets(reverb = 0.5f), PlaybackParameters.DEFAULT, bpm = null)
        val failure = IllegalStateException("The decoder stopped")
        val thrown = assertThrows(IllegalStateException::class.java) {
            save(sound) { onPiece ->
                onPiece(SoundPiece(song, 1_000, 2, SongFileSounds.RATE_HZ))
                throw failure
            }
        }
        assertEquals(failure, thrown)
        assertTrue(engine.released.await(10, TimeUnit.SECONDS))
    }
}
