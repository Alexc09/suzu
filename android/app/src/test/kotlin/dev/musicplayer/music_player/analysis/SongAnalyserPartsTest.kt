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
class SongAnalyserPartsTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")
    private val noModels = lazy<EssentiaModels> { throw AssertionError("EffNet must not load for a fill-in") }
    private val allFillInParts = setOf(SongPart.LANGUAGE, SongPart.TEMPO_KEY, SongPart.LOUDNESS)

    private class Language(private val detect: () -> LanguageGuess?) : LanguageDetector {
        override val version = 1
        override fun detect(clip16k: FloatArray): LanguageGuess? = detect()
        override fun close() {}
    }

    private class TempoKeys(private val detect: () -> TempoKey?) : TempoKeyDetector {
        override val version = 1
        override fun detect(monoSamples: FloatArray, sampleRate: Int): TempoKey? = detect()
    }

    private val japanese = Language { LanguageGuess("ja", 0.9) }
    private val tempoKey = TempoKey(120.0, 3.0, "C major", 0.8)

    @Test
    fun aDetectorThatThrowsCostsOnlyItsOwnPart() {
        val analyser = SongAnalyser(
            SineDecoder(context, seconds = 10),
            noModels,
            japanese,
            TempoKeys { throw IllegalStateException("native error") },
        )

        val song = analyser.analyse(uri, allFillInParts)

        assertEquals(setOf(SongPart.TEMPO_KEY), song.failedParts.keys)
        assertEquals(0, song.extras.tempoKeyVersion)
        assertEquals(1, song.extras.languageVersion)
        assertEquals("ja", song.extras.language?.code)
        assertEquals(R128Loudness.VERSION, song.extras.loudnessVersion)
    }

    @Test
    fun runningOutOfMemoryCostsOnlyThatPart() {
        val analyser = SongAnalyser(
            SineDecoder(context, seconds = 10),
            noModels,
            Language { throw OutOfMemoryError("Failed to allocate") },
            TempoKeys { tempoKey },
        )

        val song = analyser.analyse(uri, allFillInParts)

        assertEquals(setOf(SongPart.LANGUAGE), song.failedParts.keys)
        assertEquals(0, song.extras.languageVersion)
        assertEquals(1, song.extras.tempoKeyVersion)
        assertEquals(tempoKey, song.extras.tempoKey)
    }

    @Test
    fun anEmptyAnswerIsNotSavedAsDone() {
        val analyser = SongAnalyser(
            SineDecoder(context, seconds = 10, levelDb = null),
            noModels,
            Language { null },
            TempoKeys { null },
        )

        val song = analyser.analyse(uri, allFillInParts)

        assertEquals(allFillInParts, song.failedParts.keys)
        assertEquals(SongExtras(), song.extras)
        assertNull(song.extras.loudnessLufs)
    }
}
