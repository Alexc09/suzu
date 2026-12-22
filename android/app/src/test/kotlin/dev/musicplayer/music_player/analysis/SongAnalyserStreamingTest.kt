package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** A full analysis streams the log-mel into EffNet and still gives the whole-song path's tags. */
@RunWith(RobolectricTestRunner::class)
class SongAnalyserStreamingTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")

    private fun wholeSongTags(decoder: NoiseDecoder): PatchTags {
        val resampler = LinearResampler(22_050)
        val samples = decoder.samples()
        resampler.push(samples, samples.size)
        resampler.finish()
        return checkNotNull(FakePatchModels().wholeSong(MelSpectrogram.compute(resampler.output())))
    }

    private fun assertMatchesWholeSong(seconds: Double, declaresLength: Boolean) {
        val decoder = NoiseDecoder(context, seconds, declaresLength = declaresLength)
        val models = FakePatchModels()
        val tags = SongAnalyser(decoder, lazyOf(models)).analyse(uri)
        val whole = wholeSongTags(decoder)
        val label = "$seconds s, length declared $declaresLength"
        assertEquals(label, whole.patchCount, tags.patchCount)
        assertArrayEquals(label, whole.embedding, tags.embedding, 0f)
        val labels = HeadLabels(models.classes, whole.scores)
        assertEquals(label, labels.probability(Head.VOICE, "voice"), tags.voiceProbability, 0.0)
        assertEquals(label, labels.positive(Head.DANCEABILITY), tags.danceability, 0.0)
        assertEquals(label, labels.top(Head.STYLES, 3), tags.styles)
        assertEquals(label, labels.all(Head.INSTRUMENTS), tags.instrumentScores)
        // Flutter saves it for a song whose length Android does not know.
        assertEquals(label, seconds * 1000, tags.audioDurationMs.toDouble(), 1.0)
    }

    @Test
    fun aSongThatFitsGivesTheWholeSongTagsBitForBit() {
        assertMatchesWholeSong(70.3, declaresLength = true)
        assertMatchesWholeSong(70.3, declaresLength = false)
    }

    @Test
    fun aSongLongerThanTheHeldLogMelGivesTheWholeSongTagsBitForBit() {
        assertMatchesWholeSong(11 * 60.0 + 0.7, declaresLength = true)
    }

    @Test
    fun aSongShorterThanOnePatchIsTooShortAndNeverLoadsEffNet() {
        val models = lazy<PatchModels> { throw AssertionError("EffNet must not load") }
        assertThrows(SongTooShortException::class.java) {
            SongAnalyser(NoiseDecoder(context, 1.5), models).analyse(uri)
        }
        assertFalse(models.isInitialized())
    }
}
