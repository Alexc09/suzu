package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Test

class MiddleWindowTest {
    private fun pushInChunks(window: MiddleWindow, total: Int, chunk: Int) {
        var next = 0
        while (next < total) {
            val count = minOf(chunk, total - next)
            window.push(FloatArray(chunk) { (next + it).toFloat() }, count)
            next += count
        }
    }

    @Test
    fun aShortSongIsKeptWhole() {
        val window = MiddleWindow(sampleRate = 10, expectedFrames = 50, maxSeconds = 6)
        pushInChunks(window, total = 50, chunk = 7)
        assertArrayEquals(FloatArray(50) { it.toFloat() }, window.samples(), 0f)
    }

    @Test
    fun aLongSongKeepsOnlyItsMiddleWindowLikeTagPy() {
        // 100 frames, a 40-frame window: tag.py's dur/2 - LONG_S/2 → frames 30 to 69.
        val window = MiddleWindow(sampleRate = 10, expectedFrames = 100, maxSeconds = 4)
        pushInChunks(window, total = 100, chunk = 7)
        val kept = window.samples()
        assertEquals(40, kept.size)
        assertEquals(30f, kept.first())
        assertEquals(69f, kept.last())
    }

    @Test
    fun aDeclaredLengthIsKeptInOneBufferWithoutACopy() {
        // A growing buffer plus a copy ran out of memory on the phone for 10-minute windows.
        val window = MiddleWindow(sampleRate = 10, expectedFrames = 100, maxSeconds = 4)
        pushInChunks(window, total = 100, chunk = 7)
        assertSame(window.samples(), window.samples())
    }

    @Test
    fun aFileShorterOrLongerThanDeclaredStillKeepsWhatCame() {
        val shorter = MiddleWindow(sampleRate = 10, expectedFrames = 50, maxSeconds = 6)
        pushInChunks(shorter, total = 45, chunk = 7)
        assertArrayEquals(FloatArray(45) { it.toFloat() }, shorter.samples(), 0f)
        val longer = MiddleWindow(sampleRate = 10, expectedFrames = 50, maxSeconds = 60)
        pushInChunks(longer, total = 58, chunk = 7)
        assertArrayEquals(FloatArray(58) { it.toFloat() }, longer.samples(), 0f)
    }

    @Test
    fun anUnknownLengthKeepsEverything() {
        val window = MiddleWindow(sampleRate = 10, expectedFrames = null, maxSeconds = 1)
        pushInChunks(window, total = 30, chunk = 4)
        assertEquals(30, window.samples().size)
    }

    @Test
    fun theLanguageClipIsTheMiddle30SecondsAsTagPyCutsIt() {
        val rate = LinearResampler.OUTPUT_RATE
        val audio = FloatArray(rate * 100 + 1) { it.toFloat() }
        val clip = LanguageClip.middle(audio)
        val mid = audio.size / 2
        assertEquals(30 * rate, clip.size)
        assertEquals((mid - 15 * rate).toFloat(), clip.first())
        val short = FloatArray(rate * 10) { it.toFloat() }
        assertEquals(short.size, LanguageClip.middle(short).size)
    }
}
