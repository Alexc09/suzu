package dev.musicplayer.music_player.analysis.chords

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Against librosa 1.0.1 on the same made-up sound: cqt.txt holds frames 0, 10, 32 and 50 of `librosa.cqt` (144 bins, 24 per
 * octave, hop 2048), note_change.txt times and how much the notes change there, from `librosa.feature.chroma_cqt`.
 */
class ConstantQTest {
    private val rate = FastChords.SAMPLE_RATE
    private val sound = FloatArray(6 * rate) { i ->
        val t = i.toDouble() / rate
        val tones = if (i < 3 * rate) listOf(65.4 to .2, 130.8 to .2, 164.8 to .15, 392.0 to .1)
        else listOf(87.3 to .2, 220.0 to .15, 261.6 to .1, 1046.5 to .1)
        tones.sumOf { (f, a) -> a * sin(2 * PI * f * t) }.toFloat()
    }

    private fun reference(name: String): List<List<Double>> =
        javaClass.getResource("/analysis/$name")!!.readText().trim().lines().map { line -> line.split(" ").map { it.toDouble() } }

    private fun magnitudes(chunk: Int): Array<FloatArray> {
        val table = FrameTable(144)
        val cqt = ConstantQ(rate, 2048, 6, 24) { frame, first, values, count ->
            for (i in 0 until count) table.set(frame, first + i, values[i])
        }
        sound.asList().chunked(chunk).forEach { cqt.push(it.toFloatArray()) }
        cqt.finish()
        assertEquals(65, cqt.frameCount)
        return Array(cqt.frameCount) { f -> FloatArray(144) { table.get(f, it) } }
    }

    @Test
    fun matchesLibrosa() {
        val ours = magnitudes(4096)
        reference("cqt.txt").zip(listOf(0, 10, 32, 50)).forEach { (expected, frame) ->
            val largest = expected.max()
            for (bin in 0 until 144) {
                assertTrue("frame $frame bin $bin: ${ours[frame][bin]} for ${expected[bin]}", abs(ours[frame][bin] - expected[bin]) < 0.005 * largest)
            }
        }
    }

    @Test
    fun chunkSizeDoesNotMatter() {
        val a = magnitudes(4096)
        val b = magnitudes(777)
        for (f in a.indices) assertArrayEquals(a[f], b[f], 1e-5f)
    }

    @Test
    fun noteChangeMatchesLibrosa() {
        val notes = NoteTable()
        notes.push(sound, sound.size)
        notes.finish()
        for ((seconds, expected) in reference("note_change.txt")) assertEquals(expected, notes.change(seconds), 0.01)
    }

    @Test
    fun resamplerKeepsTimeAndLevel() {
        for ((from, to) in listOf(44_100 to 22_050, 48_000 to 22_050, 44_100 to 25_600, 16_000 to 22_050)) {
            val out = ArrayList<Float>()
            val resampler = SincResampler(from, to) { samples, count -> for (i in 0 until count) out.add(samples[i]) }
            resampler.push(FloatArray(from) { (0.5 * sin(2 * PI * 1000 * it / from)).toFloat() })
            resampler.finish()
            assertEquals(to, out.size)
            for (i in 1000 until to - 1000) assertEquals(0.5 * sin(2 * PI * 1000 * i / to), out[i].toDouble(), 1e-4)
        }
    }
}
