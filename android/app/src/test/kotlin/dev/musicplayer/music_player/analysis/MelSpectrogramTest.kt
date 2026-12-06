package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.abs

class MelSpectrogramTest {
    @Test
    fun matchesTheReferenceFrontEnd() {
        val audio = ReferenceArrays.row("resampled_16000.txt")
        val expected = ReferenceArrays.rows("mel.txt")
        val mel = MelSpectrogram.compute(audio)
        assertEquals(expected.size, MelSpectrogram.frameCount(audio.size))
        assertEquals(expected.size * MelSpectrogram.BANDS, mel.size)
        var maxDiff = 0f
        expected.forEachIndexed { frame, row ->
            for (band in row.indices) maxDiff = maxOf(maxDiff, abs(row[band] - mel[frame * MelSpectrogram.BANDS + band]))
        }
        // The reference rounds in float32 at several steps; this code keeps doubles longer.
        assertEquals(0f, maxDiff, 1e-5f)
    }

    @Test
    fun frameCountFollowsEssentiasFrameCutter() {
        assertEquals(1, MelSpectrogram.frameCount(0))
        assertEquals(2, MelSpectrogram.frameCount(1))
        assertEquals(2, MelSpectrogram.frameCount(256))
        assertEquals(3, MelSpectrogram.frameCount(257))
    }

    @Test
    fun silenceGivesZeros() {
        val mel = MelSpectrogram.compute(FloatArray(2000))
        assertArrayEquals(FloatArray(mel.size), mel, 0f)
    }

    @Test
    fun patchesAre128FramesEvery62AndDropTheLastIncompleteOne() {
        assertEquals(0, MelPatches.starts(127).size)
        assertArrayEquals(intArrayOf(0), MelPatches.starts(128))
        assertArrayEquals(intArrayOf(0), MelPatches.starts(189))
        assertArrayEquals(intArrayOf(0, 62), MelPatches.starts(190))
    }

    @Test
    fun streamingGivesExactlyTheBandsOfTheWholeSignal() {
        val random = java.util.Random(11)
        for (length in listOf(0, 1, 255, 256, 511, 512, 513, 20_000, 160_007)) {
            val audio = FloatArray(length) { random.nextFloat() * 2 - 1 }
            val whole = MelSpectrogram.compute(audio)
            val frames = FloatArrayBuilder(1)
            val stream = MelSpectrogram.Stream { row -> frames.addAll(row, row.size) }
            var start = 0
            while (start < length) {
                val count = minOf(1 + random.nextInt(3_000), length - start)
                stream.accept(audio.copyOfRange(start, start + count), count)
                start += count
            }
            stream.finish()
            assertArrayEquals("length $length", whole, frames.toArray(), 0f)
        }
    }
}
