package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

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
        override fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey? = detect()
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

    /** What a fill-in of BPM/key makes of the detector's [answer], for a song that is silent when [levelDb] is null. */
    private fun tempoKeyFillIn(answer: TempoKey, levelDb: Double?): AnalysedSong {
        val decoder = if (levelDb == null) SineDecoder(context, seconds = 10, levelDb = null) else SineDecoder(context, seconds = 10)
        return SongAnalyser(decoder, noModels, tempoKeyDetector = TempoKeys { answer }).analyse(uri, setOf(SongPart.TEMPO_KEY))
    }

    @Test
    fun silenceHasNoTempoAndNoKey() {
        // What libtempokey answers for 60 s of digital silence, and for the last-bit noise of an empty 16-bit file.
        for (answer in listOf(TempoKey(738.277, 5.0, "A minor", 0.0), TempoKey(113.606, -0.0776, "A minor", 0.0))) {
            val song = tempoKeyFillIn(answer, levelDb = null)
            assertEquals(setOf(SongPart.TEMPO_KEY), song.failedParts.keys)
            assertEquals(SongExtras(), song.extras)
        }
    }

    @Test
    fun aSongThatCanBeHeardKeepsTheDetectorsAnswer() {
        // A normal song, and a hi-hat alone: no pitch, but a tempo.
        for (answer in listOf(tempoKey, TempoKey(110.11, 2.2328, "A minor", 0.0))) {
            val song = tempoKeyFillIn(answer, levelDb = -20.0)
            assertEquals(emptyMap<SongPart, String>(), song.failedParts)
            // The loudness was only measured to tell silence: it was not asked for.
            assertEquals(SongExtras(tempoKeyVersion = 1, tempoKey = answer), song.extras)
        }
    }

    @Test
    fun aVeryQuietSongWithAKeyKeepsItsTempoAndKey() {
        val quiet = TempoKey(120.0245, 3.9789, "E minor", 0.5984)
        assertEquals(quiet, tempoKeyFillIn(quiet, levelDb = null).extras.tempoKey)
    }

    /** Remembers the audio each detector was given. */
    private class Recording : LanguageDetector, TempoKeyDetector {
        var clip: FloatArray? = null
        var window: FloatArray? = null
        override val version = 1
        override fun detect(clip16k: FloatArray): LanguageGuess {
            clip = clip16k
            return LanguageGuess("ja", 0.9)
        }
        override fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey {
            window = monoSamples.copyOf(count)
            return TempoKey(120.0, 3.0, "C major", 0.8)
        }
        override fun close() {}
    }

    /** The mono samples [SineDecoder] sends for [seconds] at [rate]. */
    private fun sineMono(seconds: Int, rate: Int): FloatArray {
        val all = mutableListOf<Float>()
        SineDecoder(context, seconds, channels = 1, rate = rate).decode(uri, {}, { chunk, count ->
            for (i in 0 until count) all.add(chunk[i])
        })
        return all.toFloatArray()
    }

    @Test
    fun theLanguageClipIsExactlyTheMiddleOfTheWholeSong() {
        val recording = Recording()
        SongAnalyser(SineDecoder(context, seconds = 70, rate = 22_050), noModels, recording)
            .analyse(uri, setOf(SongPart.LANGUAGE))
        val whole = LinearResampler.resample(sineMono(70, 22_050), 22_050)
        assertArrayEquals(LanguageClip.middle(whole), recording.clip, 0f)
    }

    @Test
    fun anHourLongSongGetsItsClipAndWindowFromOneDecode() {
        val recording = Recording()
        val decoder = SineDecoder(context, seconds = 3600, rate = 44_100)
        val song = SongAnalyser(decoder, noModels, recording, recording)
            .analyse(uri, setOf(SongPart.LANGUAGE, SongPart.TEMPO_KEY))
        assertEquals(1, decoder.decodeCount)
        assertEquals(30 * LinearResampler.OUTPUT_RATE, recording.clip!!.size)
        assertEquals(600 * 44_100, recording.window!!.size)
        assertEquals(emptyMap<SongPart, String>(), song.failedParts)
    }

    @Test
    fun aLongSongThatDeclaresNoLengthIsDecodedAgainInsteadOfHeldWhole() {
        val recording = Recording()
        val decoder = SineDecoder(context, seconds = 700, rate = 16_000, declaresLength = false)
        SongAnalyser(decoder, noModels, recording, recording).analyse(uri, setOf(SongPart.LANGUAGE, SongPart.TEMPO_KEY))
        assertEquals(2, decoder.decodeCount)
        val whole = sineMono(700, 16_000)
        assertArrayEquals(LanguageClip.middle(whole), recording.clip, 0f)
        val start = whole.size / 2 - 300 * 16_000
        assertArrayEquals(whole.copyOfRange(start, start + 600 * 16_000), recording.window, 0f)
    }

    @Test
    fun aShortSongThatDeclaresNoLengthNeedsOneDecode() {
        val recording = Recording()
        val decoder = SineDecoder(context, seconds = 40, rate = 16_000, declaresLength = false)
        SongAnalyser(decoder, noModels, recording, recording).analyse(uri, setOf(SongPart.TEMPO_KEY))
        assertEquals(1, decoder.decodeCount)
        assertEquals(40 * 16_000, recording.window!!.size)
    }

    @Test
    fun tempoKeyRunsOnItsExecutorAtTheSameTimeAsLanguage() {
        // Each detector waits for the other to start: this only finishes when they overlap.
        val bothStarted = CountDownLatch(2)
        fun meet() {
            bothStarted.countDown()
            check(bothStarted.await(10, TimeUnit.SECONDS)) { "The detectors did not run at the same time" }
        }
        val executor = Executors.newSingleThreadExecutor()
        try {
            val song = SongAnalyser(
                SineDecoder(context, seconds = 10),
                noModels,
                Language { meet().let { LanguageGuess("ja", 0.9) } },
                TempoKeys { meet().let { tempoKey } },
                executor,
            ).analyse(uri, allFillInParts)

            assertEquals(emptyMap<SongPart, String>(), song.failedParts)
            assertEquals(tempoKey, song.extras.tempoKey)
            assertEquals("ja", song.extras.language?.code)
        } finally {
            executor.shutdown()
        }
    }

    @Test
    fun aTempoKeyFailureOnItsExecutorCostsOnlyThatPart() {
        val executor = Executors.newSingleThreadExecutor()
        try {
            val song = SongAnalyser(
                SineDecoder(context, seconds = 10),
                noModels,
                japanese,
                TempoKeys { throw OutOfMemoryError("Failed to allocate") },
                executor,
            ).analyse(uri, allFillInParts)

            assertEquals(setOf(SongPart.TEMPO_KEY), song.failedParts.keys)
            assertEquals(1, song.extras.languageVersion)
        } finally {
            executor.shutdown()
        }
    }
}
