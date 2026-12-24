package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * Java heap of a full analysis (tags with a zero stand-in for the models, BPM/key, loudness,
 * language) of long made-up m4a-like songs: 44.1 kHz stereo, and, like an AAC decoder, a few
 * thousand frames more than the file declares. On a Galaxy S23 two 8.6- and 9.5-minute m4a songs
 * ran out of memory: the BPM/key window, sized to the declared length, doubled when the extra
 * frames came (a 182 MB array beside the 91 MB one).
 */
@RunWith(RobolectricTestRunner::class)
class LongSongMemoryTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")
    private val allParts = setOf(SongPart.TAGS, SongPart.LANGUAGE, SongPart.TEMPO_KEY, SongPart.LOUDNESS)

    /** Remembers how many samples BPM/key was given, without keeping them. */
    private class CountingTempoKey : TempoKeyDetector {
        var samplesGiven = -1
        override val version = 1
        override fun openSound(sampleRate: Int, expectedFrames: Long) = object : TempoKeySound {
            private var pushed = 0
            override fun push(samples: FloatArray, from: Int, count: Int) {
                pushed += count
            }
            override fun detect(): TempoKey {
                samplesGiven = pushed
                return TempoKey(120.0, 3.0, "C major", 0.8)
            }
            override fun close() {}
        }
    }

    private object Language : LanguageDetector {
        override val version = 1
        override fun detect(clip16k: FloatArray) = LanguageGuess("ja", 0.9)
        override fun close() {}
    }

    /** Heap of the analysis, after checking that BPM/key got its window from [decodes] decodes. */
    private fun analyse(seconds: Int, decodes: Int = 1): HeapPeak {
        val decoder = SineDecoder(context, seconds, rate = RATE, extraFrames = AAC_PRIMING_AND_PADDING_FRAMES)
        val tempoKey = CountingTempoKey()
        val peak = HeapPeak.of {
            val song = SongAnalyser(decoder, lazyOf(ZeroPatchModels), Language, tempoKey).analyse(uri, allParts)
            assertEquals(emptyMap<SongPart, String>(), song.failedParts)
        }
        assertEquals(decodes, decoder.decodeCount)
        val totalFrames = seconds * RATE + AAC_PRIMING_AND_PADDING_FRAMES
        assertEquals(minOf(totalFrames, TempoKeyDetector.MAX_SECONDS * RATE), tempoKey.samplesGiven)
        println("LONG_SONG_MEMORY ${seconds / 60.0} min: ${peak.live} MB live (${peak.upper} MB with garbage)")
        return peak
    }

    /** The most heap an analysis may hold, in MB: one full BPM/key window plus [HEADROOM]. */
    private val limitMb = (TempoKeyDetector.MAX_SECONDS.toLong() * RATE * Float.SIZE_BYTES * HEADROOM / MB).toLong()

    @Test
    fun anM4aALittleLongerThanItDeclaresIsNotHeldTwice() {
        val seconds = 570 // 9.5 minutes, as on the phone
        val peak = analyse(seconds)
        assertTrue("${peak.live} MB live; at most $limitMb MB", peak.live <= limitMb)
    }

    @Test
    fun aTenMinuteM4aIsAnalysedInBoundedMemory() {
        // Declared exactly 10 minutes, so the padding makes it longer than the window: like tag.py,
        // BPM/key reads the middle 10 minutes of what was decoded, found by a second decode.
        val seconds = TempoKeyDetector.MAX_SECONDS
        val peak = analyse(seconds, decodes = 2)
        assertTrue("${peak.live} MB live; at most $limitMb MB", peak.live <= limitMb)
    }

    @Test
    fun aTwoHourM4aIsAnalysedInBoundedMemory() {
        val peak = analyse(seconds = 2 * 60 * 60)
        assertTrue("${peak.live} MB live; at most $limitMb MB", peak.live <= limitMb)
    }

    private companion object {
        const val RATE = 44_100
        /** An AAC decoder's 2112 priming frames and up to one 1024-frame packet of padding. */
        const val AAC_PRIMING_AND_PADDING_FRAMES = 2112 + 1024
        const val MB = 1024.0 * 1024
        /**
         * The window (101 MB) plus half for the log-mel the tagger holds (up to 14 MB), the language
         * clip with its margins (10 MB) and chunks. Before the fix a 9.5-minute song held 313 MB.
         */
        const val HEADROOM = 1.5
    }
}
