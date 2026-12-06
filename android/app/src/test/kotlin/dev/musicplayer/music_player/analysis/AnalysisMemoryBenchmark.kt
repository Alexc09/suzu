package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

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
    /** Answers at once with zeros, so only the app's own buffers count. */
    private object ZeroModels : PatchModels {
        override val classes = FakePatchModels().classes
        override fun embed(patches: FloatArray, count: Int) = FloatArray(count * EssentiaModels.EMBEDDING_SIZE)
        override fun runHeads(embeddings: FloatArray, count: Int) =
            classes.mapValues { (_, names) -> FloatArray(count * names.size) }
    }

    private object Language : LanguageDetector {
        override val version = 1
        override fun detect(clip16k: FloatArray) = LanguageGuess("ja", 0.9)
        override fun close() {}
    }

    /** Heap growth of one run, in MB. */
    private class Peak(val upper: Long, val live: Long)

    /**
     * [Peak.upper]: the most heap in use, sampled every 2 ms; it includes garbage not yet collected.
     * [Peak.live]: the most heap left right after a full garbage collection, forced every 50 ms:
     * what the run really holds (and needs to fit in the app's heap).
     */
    private fun peakOf(work: () -> Unit): Peak {
        val runtime = Runtime.getRuntime()
        fun used() = runtime.totalMemory() - runtime.freeMemory()
        repeat(3) { System.gc() }
        val before = used()
        val peak = AtomicLong(before)
        val livePeak = AtomicLong(before)
        val running = AtomicBoolean(true)
        val sampler = Thread {
            while (running.get()) {
                peak.accumulateAndGet(used(), ::maxOf)
                Thread.sleep(2)
            }
        }.apply { start() }
        val collector = Thread {
            while (running.get()) {
                System.gc()
                livePeak.accumulateAndGet(used(), ::maxOf)
                Thread.sleep(50)
            }
        }.apply { start() }
        try {
            work()
        } finally {
            running.set(false)
            sampler.join()
            collector.join()
        }
        val mb = 1024L * 1024
        return Peak((peak.get() - before) / mb, (livePeak.get() - before) / mb)
    }

    @Test
    fun report() {
        assumeTrue(System.getenv("ANALYSIS_MEMORY_BENCH") != null)
        for (minutes in listOf(60, 120, 360)) {
            val seconds = minutes * 60
            val language = peakOf {
                SongAnalyser(SineDecoder(context, seconds), lazyOf(ZeroModels), Language).analyse(uri, setOf(SongPart.LANGUAGE))
            }
            val full = peakOf {
                SongAnalyser(SineDecoder(context, seconds), lazyOf(ZeroModels)).analyse(uri, setOf(SongPart.TAGS))
            }
            println(
                "MEMORY_BENCH $minutes min: language fill-in ${language.live} MB live (${language.upper} MB with garbage), " +
                    "full analysis ${full.live} MB live (${full.upper} MB with garbage)",
            )
        }
    }
}
