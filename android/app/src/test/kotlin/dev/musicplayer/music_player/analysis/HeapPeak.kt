package dev.musicplayer.music_player.analysis

import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/** Heap growth of one run, in MB: [upper] includes garbage not yet collected, [live] does not. */
class HeapPeak(val upper: Long, val live: Long) {
    companion object {
        private const val MB = 1024L * 1024
        private const val SAMPLE_MS = 2L
        private const val COLLECT_MS = 50L

        /**
         * [HeapPeak.upper]: the most heap in use, sampled every 2 ms. [HeapPeak.live]: the most heap
         * left right after a full garbage collection, forced every 50 ms: what [work] really holds
         * (and needs to fit in the app's heap).
         */
        fun of(work: () -> Unit): HeapPeak {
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
                    Thread.sleep(SAMPLE_MS)
                }
            }.apply { start() }
            val collector = Thread {
                while (running.get()) {
                    System.gc()
                    livePeak.accumulateAndGet(used(), ::maxOf)
                    Thread.sleep(COLLECT_MS)
                }
            }.apply { start() }
            try {
                work()
            } finally {
                running.set(false)
                sampler.join()
                collector.join()
            }
            return HeapPeak((peak.get() - before) / MB, (livePeak.get() - before) / MB)
        }
    }
}
