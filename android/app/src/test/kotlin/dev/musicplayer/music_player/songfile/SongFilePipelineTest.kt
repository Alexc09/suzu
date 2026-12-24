package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.songfile.SongFileSounds.RATE_HZ
import dev.musicplayer.music_player.songfile.SongFileSounds.frequencyHz
import dev.musicplayer.music_player.songfile.SongFileSounds.songOf
import dev.musicplayer.music_player.songfile.SongFileSounds.stereoSong
import dev.musicplayer.music_player.songfile.SongSoundException.Reason
import dev.musicplayer.music_player.sound.EffectTargets
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

/** A song through [SongFilePipeline] without effects: untouched, and with another speed and pitch. */
class SongFilePipelineTest {
    private fun save(source: SongSoundSource, playback: PlaybackParameters = PlaybackParameters.DEFAULT): CollectingSink {
        val sink = CollectingSink()
        val frames = SongFilePipeline(SongFileSound(EffectTargets.OFF, playback, bpm = null)).run(source, sink)
        assertEquals("frames told", frames, sink.frames.toLong())
        return sink
    }

    @Test
    fun `with nothing set the same samples come out, in pieces of any size`() {
        for (framesPerPiece in listOf(1, 1_152, 4_096, 30_000)) {
            val song = stereoSong(if (framesPerPiece == 1) 0.2 else 2.0)
            assertArrayEquals("$framesPerPiece frames a piece", song, save(songOf(song, framesPerPiece = framesPerPiece)).samples, 0f)
        }
    }

    @Test
    fun `one channel, another rate and a song shorter than the limiter stay as they are`() {
        val mono = FloatArray(9_600) { if (it % 100 < 50) 0.3f else -0.3f }
        val sink = save(songOf(mono, channels = 1, rateHz = 96_000))
        assertEquals(96_000 to 1, sink.sampleRateHz to sink.channels)
        assertArrayEquals(mono, sink.samples, 0f)
        val short = FloatArray(20) { 0.5f }
        assertArrayEquals(short, save(songOf(short)).samples, 0f)
    }

    @Test
    fun `speed and pitch give the right length and tones`() {
        val song = stereoSong(5.0)
        for ((speed, pitch) in listOf(0.8f to 0.8f, 0.8f to 1f, 1.5f to 1f, 1f to 0.75f, 1.25f to 1.5f)) {
            val sink = save(songOf(song), PlaybackParameters(speed, pitch))
            val name = "speed $speed, pitch $pitch"
            // Sonic may cut up to one period of its lowest tone (65 Hz) differently.
            assertEquals(name, 5.0 * RATE_HZ / speed, sink.frames.toDouble(), RATE_HZ / 65.0)
            assertEquals("the file keeps the song's rate", RATE_HZ, sink.sampleRateHz)
            val from = sink.frames / 4
            val to = sink.frames * 3 / 4
            assertEquals("$name, left", 440.0 * pitch, frequencyHz(sink.samples, 0, from, to), 440 * 0.01)
            assertEquals("$name, right", 610.0 * pitch, frequencyHz(sink.samples, 1, from, to), 610 * 0.01)
        }
    }

    @Test
    fun `more than two channels, a format that changes and a song without sound are refused`() {
        fun reasonOf(source: SongSoundSource) = assertThrows(SongSoundException::class.java) { save(source) }.reason
        assertEquals(Reason.TOO_MANY_CHANNELS, reasonOf(songOf(FloatArray(6_000), channels = 6)))
        assertEquals(Reason.NO_SOUND, reasonOf(songOf(FloatArray(0))))
        val rateChanges = SongSoundSource { onPiece ->
            onPiece(SoundPiece(FloatArray(200), 100, 2, 44_100))
            onPiece(SoundPiece(FloatArray(200), 100, 2, 22_050))
        }
        assertEquals(Reason.FORMAT_CHANGED, reasonOf(rateChanges))
    }
}
