package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MiddleWindowTest {
    /** Records what a window makes room for and passes on. */
    private class Recording : TempoKeySound {
        var room = -1L
        var kept = FloatArray(0)
        override fun push(samples: FloatArray, from: Int, count: Int) {
            kept += samples.copyOfRange(from, from + count)
        }
        override fun detect(): TempoKey? = null
        override fun close() {
            kept = FloatArray(0)
        }
    }

    private val sound = Recording()

    private fun windowOf(sampleRate: Int, expectedFrames: Long?, maxSeconds: Int = TempoKeyDetector.MAX_SECONDS) =
        MiddleWindow(sampleRate, expectedFrames, maxSeconds) { room -> sound.also { it.room = room } }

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
        val window = windowOf(sampleRate = 10, expectedFrames = 50, maxSeconds = 6)
        pushInChunks(window, total = 50, chunk = 7)
        assertArrayEquals(FloatArray(50) { it.toFloat() }, sound.kept, 0f)
    }

    @Test
    fun aLongSongKeepsOnlyItsMiddleWindowLikeTagPy() {
        // 100 frames, a 40-frame window: tag.py's dur/2 - LONG_S/2 → frames 30 to 69.
        val window = windowOf(sampleRate = 10, expectedFrames = 100, maxSeconds = 4)
        pushInChunks(window, total = 100, chunk = 7)
        val kept = sound.kept
        assertEquals(40, kept.size)
        assertEquals(30f, kept.first())
        assertEquals(69f, kept.last())
    }

    @Test
    fun aFileShorterOrLongerThanDeclaredStillKeepsWhatCame() {
        val shorter = windowOf(sampleRate = 10, expectedFrames = 50, maxSeconds = 6)
        pushInChunks(shorter, total = 45, chunk = 7)
        assertArrayEquals(FloatArray(45) { it.toFloat() }, sound.kept, 0f)
        sound.close()
        val longer = windowOf(sampleRate = 10, expectedFrames = 50, maxSeconds = 60)
        pushInChunks(longer, total = 58, chunk = 7)
        assertArrayEquals(FloatArray(58) { it.toFloat() }, sound.kept, 0f)
    }

    @Test
    fun aFileALittleLongerThanDeclaredFitsInTheRoomAskedForAtTheStart() {
        // An m4a whose AAC decoder sends padding frames beyond the declared length: the room
        // for the declared length (plus its margin) takes them; the detector's buffer never doubles.
        val window = windowOf(sampleRate = 10, expectedFrames = 50, maxSeconds = 1000)
        assertEquals(50L + 10 * MiddleWindow.OVERRUN_SECONDS, sound.room)
        pushInChunks(window, total = 53, chunk = 7)
        assertTrue(window.isComplete)
        assertArrayEquals(FloatArray(53) { it.toFloat() }, sound.kept, 0f)
    }

    @Test
    fun theRoomIsNeverLargerThanTheWindow() {
        val rate = 44_100
        val windowFrames = rate * TempoKeyDetector.MAX_SECONDS
        for (declared in listOf(null, 9L * 60 * rate + 30 * rate, 2L * 60 * 60 * rate)) {
            windowOf(rate, declared)
            assertEquals(windowFrames.toLong(), sound.room)
        }
        windowOf(rate, 5L * 60 * rate)
        assertEquals((5L * 60 + MiddleWindow.OVERRUN_SECONDS) * rate, sound.room)
    }

    @Test
    fun aFileFarLongerThanDeclaredKeepsNothingRatherThanTheWholeSong() {
        // Declared 5 s, but 9 s came: more than the 6-second window, so decode again.
        val window = windowOf(sampleRate = 10, expectedFrames = 50, maxSeconds = 6)
        pushInChunks(window, total = 90, chunk = 7)
        assertFalse(window.isComplete)
        assertEquals(90, window.receivedFrames)
    }

    @Test
    fun anUnknownLengthKeepsEverythingUpToTheWindow() {
        val window = windowOf(sampleRate = 10, expectedFrames = null, maxSeconds = 3)
        pushInChunks(window, total = 30, chunk = 4)
        assertTrue(window.isComplete)
        assertEquals(30, sound.kept.size)
    }

    @Test
    fun anUnknownLengthLongerThanTheWindowKeepsNothingAndCountsTheFrames() {
        // An hour-long mix whose file declares no length must not be held whole.
        val window = windowOf(sampleRate = 10, expectedFrames = null, maxSeconds = 1)
        pushInChunks(window, total = 30, chunk = 4)
        assertFalse(window.isComplete)
        assertEquals(30L, window.receivedFrames)
    }

    @Test
    fun theLanguageClipKeeperCutsTheSameClipWithoutTheWholeSong() {
        val rate = LinearResampler.OUTPUT_RATE
        val total = rate * 200 + 7
        val audio = FloatArray(total) { it.toFloat() }
        val expected = LanguageClip.middle(audio)
        // Declared length right, a little off (MP3 estimates), and far off.
        for ((declared, isKept) in listOf(total.toLong() to true, total + 5L * rate to true, total - 3L * rate to true)) {
            val keeper = LanguageClip.Keeper(declared, marginSeconds = 10)
            for (start in 0 until total step 4096) {
                val count = minOf(4096, total - start)
                keeper.accept(audio.copyOfRange(start, start + count), count)
            }
            assertEquals(isKept, keeper.clip() != null)
            assertArrayEquals(expected, keeper.clip(), 0f)
        }
        val farOff = LanguageClip.Keeper(total + 60L * rate, marginSeconds = 10)
        farOff.accept(audio, total)
        assertNull(farOff.clip())
        val unknown = LanguageClip.Keeper(null)
        unknown.accept(audio, total)
        assertNull(unknown.clip())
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
