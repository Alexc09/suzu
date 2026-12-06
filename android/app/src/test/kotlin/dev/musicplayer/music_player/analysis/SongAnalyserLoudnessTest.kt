package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class SongAnalyserLoudnessTest {
    private val context: Context = ApplicationProvider.getApplicationContext()

    private val noModels = lazy<EssentiaModels> { throw AssertionError("EffNet must not load for this fill-in") }

    private object FailingLanguageDetector : LanguageDetector {
        override val version = 1
        override fun detect(clip16k: FloatArray): LanguageGuess? = throw AssertionError("Whisper must not run")
        override fun close() {}
    }

    @Test
    fun aLoudnessFillInMeasuresAllChannelsWithoutLoadingTheModels() {
        val decoder = SineDecoder(context, seconds = 10)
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
        val analyser = SongAnalyser(SineDecoder(context, seconds = 10), noModels)

        val song = analyser.analyse(Uri.parse("content://song/1"), setOf(SongPart.LANGUAGE))

        assertEquals(0, song.extras.loudnessVersion)
        assertNull(song.extras.loudnessLufs)
    }
}
