package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import kotlin.math.PI
import kotlin.math.pow
import kotlin.math.sin

@RunWith(RobolectricTestRunner::class)
class SongAnalyserLoudnessTest {
    private val context: Context = ApplicationProvider.getApplicationContext()

    /** Sends [seconds] of a stereo 1 kHz sine at −23 dBFS, in chunks, as the platform decoder would. */
    private inner class SineDecoder(private val seconds: Int, private val channels: Int = 2) : AudioDecoder(context) {
        var decodeCount = 0

        override fun decode(
            uri: Uri,
            onFormat: (DecodedFormat) -> Unit,
            onMono: (FloatArray, Int) -> Unit,
            onInterleaved: InterleavedChunk?,
        ): Int {
            decodeCount++
            val rate = 44_100
            onFormat(DecodedFormat(rate, seconds.toLong() * rate))
            val frames = 4096
            val chunk = FloatArray(frames * channels)
            val mono = FloatArray(frames)
            val amplitude = 10.0.pow(-23.0 / 20.0)
            var n = 0
            while (n < seconds * rate) {
                val count = minOf(frames, seconds * rate - n)
                for (f in 0 until count) {
                    val value = (amplitude * sin(2 * PI * 1000.0 * (n + f) / rate)).toFloat()
                    for (c in 0 until channels) chunk[f * channels + c] = value
                    mono[f] = value
                }
                onInterleaved?.invoke(chunk, count, channels)
                onMono(mono, count)
                n += count
            }
            return rate
        }
    }

    private val noModels = lazy<EssentiaModels> { throw AssertionError("EffNet must not load for this fill-in") }

    private object FailingLanguageDetector : LanguageDetector {
        override val version = 1
        override fun detect(clip16k: FloatArray): LanguageGuess? = throw AssertionError("Whisper must not run")
        override fun close() {}
    }

    @Test
    fun aLoudnessFillInMeasuresAllChannelsWithoutLoadingTheModels() {
        val decoder = SineDecoder(seconds = 10)
        val analyser = SongAnalyser(decoder, noModels, FailingLanguageDetector)

        val song = analyser.analyse(Uri.parse("content://song/1"), setOf(SongPart.LOUDNESS))

        assertNull(song.tags)
        assertEquals(1, decoder.decodeCount)
        assertEquals(R128Loudness.VERSION, song.extras.loudnessVersion)
        assertEquals(-23.0, song.extras.loudnessLufs!!, 0.1)
        assertEquals(0, song.extras.languageVersion)
        assertEquals(0, song.extras.tempoKeyVersion)
    }

    @Test
    fun aFillInWithoutLoudnessLeavesItUnmeasured() {
        val analyser = SongAnalyser(SineDecoder(seconds = 10), noModels)

        val song = analyser.analyse(Uri.parse("content://song/1"), setOf(SongPart.LANGUAGE))

        assertEquals(0, song.extras.loudnessVersion)
        assertNull(song.extras.loudnessLufs)
    }
}
