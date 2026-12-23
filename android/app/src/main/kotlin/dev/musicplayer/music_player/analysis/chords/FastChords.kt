package dev.musicplayer.music_player.analysis.chords

import kotlin.math.exp
import kotlin.math.ln

/** ChordMini's network: [FastChords.WINDOW_FRAMES] rows of features in, as many rows of [FastChords.CLASSES] scores out. */
fun interface ChordNetwork {
    fun scores(window: FloatArray): FloatArray
}

/**
 * The "Fast" chords: ChordMini's BTC network (MIT, LICENCES.md) over the constant-Q transform, with the
 * settings of its README, but chords keep their own start times: less smoothing, frames centred on their
 * time, and changes moved to a beat or half beat nearby.
 *
 * Push the song's mono sound at [SAMPLE_RATE] into [push], then call [finish] and [find]. Call [listen] after each push
 * and [settle] when more beats are known, and the memory stays the same for a song of any length; the chords do too.
 */
class FastChords {
    private val features = FrameTable(FEATURE_BINS)
    private val notes = NoteTable()
    private var samples = 0L

    /** The best class of each frame that the network is done with. */
    private var labels = IntArray(FIRST_LABELS)
    private var nextWindow = 0

    /** The scores of the last window's second half, which the next window adds to. */
    private var carried = FloatArray(STRIDE * CLASSES)

    private val cqt = ConstantQ(SAMPLE_RATE, HOP, FEATURE_OCTAVES, FEATURE_BINS / FEATURE_OCTAVES) { frame, firstBin, values, count ->
        for (i in 0 until count) features.set(frame, firstBin + i, ln(values[i] + LOG_FLOOR))
    }

    fun push(sound: FloatArray, count: Int) {
        samples += count
        cqt.push(sound, count)
        notes.push(sound, count)
    }

    fun finish() {
        cqt.finish()
        notes.finish()
    }

    /** Runs the network over the sound that is there. */
    fun listen(network: ChordNetwork) {
        // The song's last window is another one: it has the song's end and gives all its rows. So only with sound after it.
        while (cqt.completeFrames > nextWindow * STRIDE + WINDOW_FRAMES) runWindow(network, Int.MAX_VALUE, isLast = false)
    }

    /** [beats] are the first ones of the song and will not change any more. */
    fun settle(beats: DoubleArray) = notes.rememberChanges(ChordTiming.grid(beats))

    /** [onWindow] gets the part of the network's work that is done; it may throw to stop. */
    fun find(network: ChordNetwork, beats: DoubleArray, onWindow: (Double) -> Unit): List<SongChord> {
        val seconds = samples.toDouble() / SAMPLE_RATE
        val labels = labels(network, onWindow)
        if (labels.isEmpty()) return emptyList()
        val found = ChordTiming.dropShort(ChordTiming.segments(labels, HOP.toDouble() / SAMPLE_RATE, seconds))
        return toChords(ChordTiming.snap(found, beats, notes::change), seconds)
    }

    /** The best class of every frame: half-overlapping windows, each smoothed in time, their scores added up. */
    private fun labels(network: ChordNetwork, onWindow: (Double) -> Unit): IntArray {
        val frames = cqt.frameCount
        val padded = (frames + WINDOW_FRAMES - 1) / WINDOW_FRAMES * WINDOW_FRAMES
        val windows = if (frames == 0) 0 else (padded - WINDOW_FRAMES) / STRIDE + 1
        while (nextWindow < windows) {
            runWindow(network, frames, isLast = nextWindow == windows - 1)
            onWindow(nextWindow.toDouble() / windows)
        }
        return labels.copyOf(frames)
    }

    private fun runWindow(network: ChordNetwork, frames: Int, isLast: Boolean) {
        val start = nextWindow * STRIDE
        val window = FloatArray(WINDOW_FRAMES * FEATURE_BINS)
        for (f in 0 until WINDOW_FRAMES) for (b in 0 until FEATURE_BINS) {
            // Rows after the song's end are 0 before the scaling, as in ChordMini.
            val value = if (start + f < frames) features.get(start + f, b) else 0f
            window[f * FEATURE_BINS + b] = (value - FEATURE_MEAN) / FEATURE_STD
        }
        val scores = smooth(network.scores(window))
        for (i in carried.indices) scores[i] += carried[i]
        val done = minOf(if (isLast) WINDOW_FRAMES else STRIDE, frames - start)
        if (start + done > labels.size) labels = labels.copyOf(2 * labels.size + WINDOW_FRAMES)
        for (f in 0 until done) labels[start + f] = best(scores, f * CLASSES)
        carried = scores.copyOfRange(STRIDE * CLASSES, WINDOW_FRAMES * CLASSES)
        nextWindow++
        features.forgetBefore(start + STRIDE)
    }

    private fun smooth(scores: FloatArray): FloatArray {
        check(scores.size == WINDOW_FRAMES * CLASSES) { "The chord model gave ${scores.size} scores" }
        val out = FloatArray(scores.size)
        for (f in 0 until WINDOW_FRAMES) for (k in SMOOTHING.indices) {
            val from = (f + k - SMOOTHING.size / 2).coerceIn(0, WINDOW_FRAMES - 1) * CLASSES
            for (c in 0 until CLASSES) out[f * CLASSES + c] += SMOOTHING[k] * scores[from + c]
        }
        return out
    }

    private fun best(scores: FloatArray, from: Int): Int {
        var best = 0
        for (c in 1 until CLASSES) if (scores[from + c] > scores[from + best]) best = c
        return best
    }

    private fun toChords(segments: List<Segment>, seconds: Double): List<SongChord> {
        // "Unknown chord" and "no chord" look the same on screen. Each chord lasts until the next one.
        val merged = ChordTiming.merge(segments.map { it.copy(label = minOf(it.label, FIRST_WITHOUT_CHORD)) })
        return merged.mapIndexed { i, segment ->
            val start = if (i == 0) 0.0 else segment.start
            val end = merged.getOrNull(i + 1)?.start ?: seconds
            val hasChord = segment.label < FIRST_WITHOUT_CHORD
            SongChord(
                millis(start),
                millis(end),
                if (hasChord) segment.label / QUALITIES.size else null,
                if (hasChord) QUALITIES[segment.label % QUALITIES.size] else "",
            )
        }
    }

    companion object {
        const val SAMPLE_RATE = 22_050
        const val WINDOW_FRAMES = 108
        const val FEATURE_BINS = 144
        const val CLASSES = 170
        private const val HOP = 2048
        private const val FEATURE_OCTAVES = 6
        private const val STRIDE = WINDOW_FRAMES / 2
        private const val FIRST_LABELS = 4096
        private const val LOG_FLOOR = 1e-6f

        /** The training set's mean and spread, from the model file ("normalization"). */
        private const val FEATURE_MEAN = -2.3697538f
        private const val FEATURE_STD = 1.9627079f

        /** Classes 0–167 are 12 roots × these kinds, in ChordMini's order and Tsumugi's names; 168 = unknown, 169 = none. */
        private val QUALITIES = listOf("m", "", "dim", "aug", "m6", "6", "m7", "mM7", "M7", "7", "dim7", "m7-5", "sus2", "sus4")
        private const val FIRST_WITHOUT_CHORD = 168

        /** A Gaussian over 9 frames with a spread of 9/6 frames. */
        private val SMOOTHING = FloatArray(9) { exp(-0.5 * ((it - 4) / 1.5) * ((it - 4) / 1.5)).toFloat() }
            .let { kernel -> kernel.sum().let { sum -> FloatArray(kernel.size) { kernel[it] / sum } } }

        fun millis(seconds: Double): Long = Math.round(seconds * 1000)
    }
}
