package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Random

class PatchTaggerTest {
    private fun randomMel(frames: Int, seed: Long = 3): FloatArray {
        val random = Random(seed)
        return FloatArray(frames * MelSpectrogram.BANDS) { random.nextFloat() * 4 }
    }

    private fun streamed(mel: FloatArray, models: FakePatchModels, maxHeldFrames: Int, expectedFrames: Long?): PatchTags? {
        val tagger = PatchTagger(expectedFrames, maxHeldFrames) { models }
        val row = FloatArray(MelSpectrogram.BANDS)
        for (f in 0 until mel.size / MelSpectrogram.BANDS) {
            System.arraycopy(mel, f * MelSpectrogram.BANDS, row, 0, MelSpectrogram.BANDS)
            tagger.accept(row)
            row.fill(Float.NaN) // The sink may reuse the row: the tagger must have copied it.
        }
        return tagger.finish()
    }

    private fun assertSame(label: String, expected: PatchTags, actual: PatchTags) {
        assertEquals(label, expected.patchCount, actual.patchCount)
        assertArrayEquals(label, expected.embedding, actual.embedding, 0f)
        assertEquals(label, expected.scores.keys, actual.scores.keys)
        for ((head, values) in expected.scores) assertArrayEquals("$label $head", values, actual.scores.getValue(head), 0.0)
    }

    @Test
    fun streamedPatchesGiveTheWholeSongResultBitForBit() {
        // 128 = one patch; 1058 = exactly one full batch of 16; 2050 = 32 patches + 1 frame short of 33.
        val lengths = listOf(128, 189, 190, 1057, 1058, 1059, 1120, 2050, 2052, 5000)
        for (frames in lengths) {
            val mel = randomMel(frames, seed = frames.toLong())
            val reference = FakePatchModels()
            val whole = checkNotNull(reference.wholeSong(mel))
            for (maxHeld in listOf(PatchTagger.MIN_HELD_FRAMES, 1500, PatchTagger.MAX_HELD_FRAMES)) {
                for (expected in listOf(frames.toLong(), null, 10L)) {
                    val models = FakePatchModels()
                    val label = "$frames frames, holding $maxHeld, expecting $expected"
                    assertSame(label, whole, checkNotNull(streamed(mel, models, maxHeld, expected)))
                    assertEquals(label, reference.batchSizes, models.batchSizes)
                }
            }
        }
    }

    @Test
    fun aSongShorterThanOnePatchNeverLoadsTheModels() {
        val tagger = PatchTagger(127, PatchTagger.MIN_HELD_FRAMES) { throw AssertionError("models loaded") }
        val row = FloatArray(MelSpectrogram.BANDS)
        repeat(127) { tagger.accept(row) }
        assertNull(tagger.finish())
    }

    @Test
    fun aSongThatFitsRunsEffNetOnlyAtTheEndAndALongerOneWhileStreaming() {
        val models = FakePatchModels()
        val tagger = PatchTagger(null, 1500) { models }
        val row = FloatArray(MelSpectrogram.BANDS)
        repeat(1500) { tagger.accept(row) }
        assertTrue("nothing runs while the frames fit", models.batchSizes.isEmpty())
        tagger.accept(row)
        // The 1,501st frame does not fit: one full batch of the 23 complete patches ran to make room.
        assertEquals(listOf(16), models.batchSizes)
        repeat(20_000) { tagger.accept(row) }
        tagger.finish()
        assertEquals((21_501 - 128) / 62 + 1, models.batchSizes.sum())
        assertTrue(models.batchSizes.dropLast(1).all { it == PatchTagger.BATCH_SIZE })
    }

    @Test
    fun theLogMelStreamFeedsTheTaggerTheSameFramesAsTheWholeSignal() {
        val random = Random(9)
        val audio = FloatArray(16_000 * 20 + 77) { random.nextFloat() * 2 - 1 }
        val models = FakePatchModels()
        val tagger = PatchTagger(null, PatchTagger.MIN_HELD_FRAMES) { models }
        val stream = MelSpectrogram.Stream(tagger)
        var start = 0
        while (start < audio.size) {
            val count = minOf(1 + random.nextInt(5_000), audio.size - start)
            stream.accept(audio.copyOfRange(start, start + count), count)
            start += count
        }
        stream.finish()
        assertSame("20 s", checkNotNull(FakePatchModels().wholeSong(MelSpectrogram.compute(audio))), checkNotNull(tagger.finish()))
    }
}
