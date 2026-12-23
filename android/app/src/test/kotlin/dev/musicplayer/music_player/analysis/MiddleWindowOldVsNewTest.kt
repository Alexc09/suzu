package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * The fixed BPM/key window (allocated once, handed over with a count) gives the detector exactly the
 * samples the old one did (a growing buffer trimmed by a copy, from commit 5f405d2), bit for bit, for
 * songs that match their declared length, come out a little longer (AAC padding) or shorter, far
 * longer, longer than the window, or declare no length. The decoder, resampler, log-mel, EffNet,
 * language clip and loudness code did not change, so tags, embedding, language and loudness are the
 * same by construction; BPM and key depend only on these samples.
 */
@RunWith(RobolectricTestRunner::class)
class MiddleWindowOldVsNewTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")

    /** The pre-fix MiddleWindow, kept unchanged as the reference. */
    private class OldMiddleWindow(sampleRate: Int, expectedFrames: Long?, maxSeconds: Int = TempoKeyDetector.MAX_SECONDS) {
        private val windowFrames = sampleRate.toLong() * maxSeconds
        private val start: Long =
            if (expectedFrames != null && expectedFrames > windowFrames) expectedFrames / 2 - windowFrames / 2 else 0L
        private val end: Long =
            if (expectedFrames != null && expectedFrames > windowFrames) start + windowFrames else Long.MAX_VALUE
        private var kept: FloatArrayBuilder? = FloatArrayBuilder(
            if (expectedFrames != null && expectedFrames > 0) minOf(expectedFrames, windowFrames).toInt() else 1 shl 20,
        )
        var receivedFrames = 0L
            private set
        val isComplete: Boolean get() = kept != null

        fun push(samples: FloatArray, count: Int) {
            val builder = kept
            if (builder != null) {
                if (end == Long.MAX_VALUE && receivedFrames + count > windowFrames) {
                    kept = null
                } else {
                    val from = maxOf(start - receivedFrames, 0L)
                    val to = minOf(end - receivedFrames, count.toLong())
                    if (to > from) {
                        val slice = if (from == 0L) samples else samples.copyOfRange(from.toInt(), to.toInt())
                        builder.addAll(slice, (to - from).toInt())
                    }
                }
            }
            receivedFrames += count
        }

        fun samples(): FloatArray = checkNotNull(kept).takeArray()
    }

    /**
     * Sends [frames] frames whose every sample is different (so a window shifted by even one sample
     * fails), declaring [declared] (null: no length), in 1024-frame chunks like an AAC decoder.
     */
    private class RampDecoder(private val frames: Long, private val declared: Long?) : AudioDecoder(
        ApplicationProvider.getApplicationContext(),
        mp3 = null,
    ) {
        var decodeCount = 0

        override fun decode(
            uri: Uri,
            onFormat: (DecodedFormat) -> Unit,
            onMono: (FloatArray, Int) -> Unit,
            onInterleaved: InterleavedChunk?,
        ): Int {
            decodeCount++
            onFormat(DecodedFormat(RATE, declared))
            val chunk = FloatArray(CHUNK)
            var n = 0L
            while (n < frames) {
                val count = minOf(CHUNK.toLong(), frames - n).toInt()
                for (i in 0 until count) chunk[i] = sampleAt(n + i)
                onMono(chunk, count)
                n += count
            }
            return RATE
        }
    }

    private class Recording : TempoKeyDetector {
        var window: FloatArray? = null
        override val version = 1
        override fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey {
            window = monoSamples.copyOf(count)
            return TempoKey(120.0, 3.0, "C major", 0.8)
        }
    }

    /** What the old analyser gave BPM/key: its window, or after a second decode with the real length. */
    private fun oldWindow(frames: Long, declared: Long?): FloatArray {
        fun decodeInto(window: OldMiddleWindow) {
            var n = 0L
            while (n < frames) {
                val count = minOf(CHUNK.toLong(), frames - n).toInt()
                window.push(FloatArray(count) { sampleAt(n + it) }, count)
                n += count
            }
        }
        val first = OldMiddleWindow(RATE, declared).also(::decodeInto)
        if (first.isComplete) return first.samples()
        return OldMiddleWindow(RATE, first.receivedFrames).also(::decodeInto).samples()
    }

    /** Length from the first frame's bitrate, 32 kbps for silence, in a file of changing bitrate. */
    @Test
    fun aSongDeclaredFarTooLongIsDecodedAgainWithItsRealLength() {
        val frames = 240L * RATE
        for (declaredSeconds in listOf(785L, 1847L)) {
            val recording = Recording()
            val decoder = RampDecoder(frames, declaredSeconds * RATE)
            val song = SongAnalyser(decoder, lazy { error("No tags wanted") }, tempoKeyDetector = recording)
                .analyse(uri, setOf(SongPart.TEMPO_KEY))
            val whole = FloatArray(frames.toInt()) { sampleAt(it.toLong()) }
            assertArrayEquals("declared $declaredSeconds s", whole, recording.window, 0f)
            assertEquals(2, decoder.decodeCount)
            assertEquals(emptyMap<SongPart, String>(), song.failedParts)
        }
    }

    @Test
    fun aLongSongAFewSamplesShorterThanDeclaredIsDecodedOnce() {
        val decoder = RampDecoder(600L * RATE + 100, 601L * RATE)
        SongAnalyser(decoder, lazy { error("No tags wanted") }, tempoKeyDetector = Recording())
            .analyse(uri, setOf(SongPart.TEMPO_KEY))
        assertEquals(1, decoder.decodeCount)
    }

    @Test
    fun theDetectorGetsTheSameSamplesAsBeforeTheFix() {
        val seconds = RATE.toLong()
        val aacPadding = 2112L + 1024
        // (frames sent, length declared)
        val songs = listOf(
            300 * seconds to 300 * seconds, // exactly as declared
            300 * seconds + aacPadding to 300 * seconds, // the phone's m4a case
            290 * seconds to 300 * seconds, // shorter than declared
            330 * seconds to 300 * seconds, // within the margin
            380 * seconds to 300 * seconds, // past the margin: decoded again
            620 * seconds to 590 * seconds, // past the window: decoded again
            600 * seconds + aacPadding to 600 * seconds, // 10 minutes plus padding: decoded again
            1300 * seconds to 1300 * seconds, // longer than the window: the middle 10 minutes
            1300 * seconds + aacPadding to 1300 * seconds,
            1300 * seconds to 1250 * seconds, // longer than declared, both past the window
            200 * seconds to null, // no length
            700 * seconds to null, // no length, past the window: decoded again
            1L to 1L,
        )
        for ((frames, declared) in songs) {
            val recording = Recording()
            val decoder = RampDecoder(frames, declared)
            SongAnalyser(decoder, lazy { error("No tags wanted") }, tempoKeyDetector = recording)
                .analyse(uri, setOf(SongPart.TEMPO_KEY))
            assertArrayEquals("$frames frames declared as $declared", oldWindow(frames, declared), recording.window, 0f)
        }
    }

    @Test
    fun anM4aALittleLongerThanDeclaredStillNeedsOneDecode() {
        val decoder = RampDecoder(300L * RATE + 3136, 300L * RATE)
        SongAnalyser(decoder, lazy { error("No tags wanted") }, tempoKeyDetector = Recording())
            .analyse(uri, setOf(SongPart.TEMPO_KEY))
        assertEquals(1, decoder.decodeCount)
    }

    private companion object {
        /** Low, so a 1300-second song stays under 2^24 samples, where every float ramp value is exact. */
        const val RATE = 8_000
        const val CHUNK = 1024
        private const val RAMP_PERIOD = 1 shl 24

        fun sampleAt(n: Long): Float = (n % RAMP_PERIOD).toFloat() / RAMP_PERIOD
    }
}
