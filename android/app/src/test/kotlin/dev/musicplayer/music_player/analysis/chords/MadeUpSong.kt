package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import android.net.Uri
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.DecodedFormat
import dev.musicplayer.music_player.analysis.InterleavedChunk
import dev.musicplayer.music_player.analysis.wholePieceFinder
import java.util.Random
import kotlin.math.PI
import kotlin.math.pow
import kotlin.math.sin

/**
 * A made-up song of any length, made while it is read: a major chord of a random root every [CHORD_SECONDS], and a click
 * on each beat (two a second, each up to 20 ms early or late) that [clickFinder] finds again.
 */
class MadeUpSong(
    context: Context,
    val seconds: Int,
    private val rate: Int = 44_100,
    private val channels: Int = 2,
    private val seed: Long = 11,
) : AudioDecoder(context, mp3 = null) {
    private val chordFrames = rate * CHORD_SECONDS
    private val sounds = Array(12) { root ->
        FloatArray(chordFrames) { i -> TONES.sumOf { 0.2 * sin(2 * PI * C3_HZ * 2.0.pow((root + it) / 12.0) * i / rate) }.toFloat() }
    }

    override fun decode(
        uri: Uri,
        onFormat: (DecodedFormat) -> Unit,
        onMono: (FloatArray, Int) -> Unit,
        onInterleaved: InterleavedChunk?,
    ): Int {
        val total = seconds.toLong() * rate
        onFormat(DecodedFormat(rate, total))
        val roots = Random(seed)
        val clicks = Random(seed + 1)
        var root = roots.nextInt(12)
        var beat = 0L
        fun clickAt() = ((beat + 0.5) * rate / 2 + (clicks.nextDouble() - 0.5) * 0.04 * rate).toLong()
        var click = clickAt()
        val mono = FloatArray(CHUNK)
        val all = FloatArray(CHUNK * channels)
        var at = 0L
        while (at < total) {
            val count = minOf(CHUNK.toLong(), total - at).toInt()
            for (i in 0 until count) {
                val inChord = ((at + i) % chordFrames).toInt()
                if (inChord == 0 && at + i > 0) root = roots.nextInt(12)
                mono[i] = sounds[root][inChord]
                if (at + i == click) {
                    mono[i] = CLICK
                    beat++
                    click = clickAt()
                }
                for (c in 0 until channels) all[i * channels + c] = mono[i]
            }
            onInterleaved?.invoke(all, count, channels)
            onMono(mono, count)
            at += count
        }
        return rate
    }

    companion object {
        const val CHORD_SECONDS = 2
        private const val CHUNK = 4096
        private const val C3_HZ = 130.8128
        private const val CLICK = 1.5f
        private val TONES = listOf(0, 4, 7, 12)

        val clickFinder = wholePieceFinder { samples, count, rate, progress ->
            progress.onProgress(1f)
            BeatsAndKey((0 until count).filter { samples[it] > 1.2f }.map { it.toDouble() / rate }.toDoubleArray(), "A minor")
        }

        /** Hears the root whose notes are loudest in each row of features; major chords only. */
        fun rootNetwork() = ChordNetwork { window ->
            val out = FloatArray(FastChords.WINDOW_FRAMES * FastChords.CLASSES)
            for (f in 0 until FastChords.WINDOW_FRAMES) for (root in 0 until 12) {
                var sum = 0f
                for (tone in TONES) sum += window[f * FastChords.FEATURE_BINS + 2 * (24 + root + tone)]
                out[f * FastChords.CLASSES + root * 14 + 1] = sum
            }
            out
        }
    }
}
