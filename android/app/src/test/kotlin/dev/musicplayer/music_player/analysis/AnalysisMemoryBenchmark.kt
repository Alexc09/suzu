package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * Peak Java heap of a language fill-in and of a full analysis (decode → log-mel → EffNet patches →
 * heads, with a stand-in for the models, whose own memory is native and not counted), for long
 * synthetic songs (44.1 kHz stereo sine). Run on demand only:
 * `ANALYSIS_MEMORY_BENCH=1 ./gradlew :app:testDebugUnitTest --tests '*AnalysisMemoryBenchmark*' -i`.
 * Gives the live heap (what is left after garbage collections) and an upper bound with garbage.
 */
@RunWith(RobolectricTestRunner::class)
class AnalysisMemoryBenchmark {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")
    private object Language : LanguageDetector {
        override val version = 1
        override fun detect(clip16k: FloatArray) = LanguageGuess("ja", 0.9)
        override fun close() {}
    }

    @Test
    fun report() {
        assumeTrue(System.getenv("ANALYSIS_MEMORY_BENCH") != null)
        for (minutes in listOf(60, 120, 360)) {
            val seconds = minutes * 60
            val language = HeapPeak.of {
                SongAnalyser(SineDecoder(context, seconds), lazyOf(ZeroPatchModels), Language).analyse(uri, setOf(SongPart.LANGUAGE))
            }
            val full = HeapPeak.of {
                SongAnalyser(SineDecoder(context, seconds), lazyOf(ZeroPatchModels)).analyse(uri, setOf(SongPart.TAGS))
            }
            println(
                "MEMORY_BENCH $minutes min: language fill-in ${language.live} MB live (${language.upper} MB with garbage), " +
                    "full analysis ${full.live} MB live (${full.upper} MB with garbage)",
            )
        }
    }
}
