package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * Peak Java heap of a language fill-in and of the decode → log-mel part of a full analysis, for
 * long synthetic songs (44.1 kHz stereo sine). Run on demand only:
 * `ANALYSIS_MEMORY_BENCH=1 ./gradlew :app:testDebugUnitTest --tests '*AnalysisMemoryBenchmark*' -i`.
 * The heap in use is sampled every 2 ms; it includes garbage not yet collected, so it is an upper
 * bound.
 */
@RunWith(RobolectricTestRunner::class)
class AnalysisMemoryBenchmark {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")
    private val modelsStop = lazy<EssentiaModels> { throw StopHere() }

    private class StopHere : Error()

    private object Language : LanguageDetector {
        override val version = 1
        override fun detect(clip16k: FloatArray) = LanguageGuess("ja", 0.9)
        override fun close() {}
    }

    private fun peakMb(work: () -> Unit): Long {
        val runtime = Runtime.getRuntime()
        fun used() = runtime.totalMemory() - runtime.freeMemory()
        repeat(3) { System.gc() }
        val before = used()
        val peak = java.util.concurrent.atomic.AtomicLong(before)
        val running = java.util.concurrent.atomic.AtomicBoolean(true)
        val sampler = Thread {
            while (running.get()) {
                peak.accumulateAndGet(used(), ::maxOf)
                Thread.sleep(2)
            }
        }.apply { start() }
        work()
        running.set(false)
        sampler.join()
        return (peak.get() - before) / (1024 * 1024)
    }

    @Test
    fun report() {
        assumeTrue(System.getenv("ANALYSIS_MEMORY_BENCH") != null)
        for (minutes in listOf(15, 30, 60)) {
            val seconds = minutes * 60
            val language = peakMb {
                SongAnalyser(SineDecoder(context, seconds), modelsStop, Language).analyse(uri, setOf(SongPart.LANGUAGE))
            }
            val full = peakMb {
                try {
                    SongAnalyser(SineDecoder(context, seconds), modelsStop).analyse(uri, setOf(SongPart.TAGS))
                } catch (_: StopHere) {
                    // EffNet would load here; the log-mel bands are made by now.
                }
            }
            println("MEMORY_BENCH ${minutes} min: language fill-in peak $language MB, decode+mel peak $full MB")
        }
    }
}
