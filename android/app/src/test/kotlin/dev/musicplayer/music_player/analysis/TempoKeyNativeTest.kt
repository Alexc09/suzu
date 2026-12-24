package dev.musicplayer.music_player.analysis

import dev.musicplayer.music_player.analysis.chords.BeatsAndKey
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertThrows
import org.junit.Assume.assumeNotNull
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

/**
 * The real libtempokey, called through Kotlin on the computer. Skipped when the library is not there; how to build it and
 * run this: src/main/cpp/tempokey/README.md. The sounds have a clear beat: Essentia adds a little noise from the
 * process's own rand(), which moves the answers for an unclear one.
 */
@RunWith(RobolectricTestRunner::class)
class TempoKeyNativeTest {
    private val native = TempoKeyNative.ifAvailable()

    @Before
    fun onlyWithTheLibrary() = assumeNotNull(native)

    /** An A major chord with a short noise twice a second. */
    private fun song(rate: Int, seconds: Int): FloatArray {
        val noise = java.util.Random(1)
        return FloatArray(rate * seconds) { i ->
            val sinceBeat = (i % (rate / 2)).toDouble() / rate
            val chord = CHORD_HZ.sumOf { 0.1 * sin(2 * PI * it * i / rate) }
            (chord + 0.5 * exp(-60 * sinceBeat) * noise.nextGaussian()).toFloat()
        }
    }

    private fun open(rate: Int, frames: Int) = EssentiaSound(native!!, rate, frames.toLong())

    private fun answers(song: FloatArray, rate: Int, block: Int): Pair<TempoKey?, BeatsAndKey?> =
        open(rate, song.size).use { sound ->
            for (at in song.indices step block) sound.push(song, at, minOf(block, song.size - at))
            sound.detect() to sound.beats { true }
        }

    @Test
    fun theBlockSizeDoesNotChangeTheAnswers() {
        for (rate in listOf(44_100, 48_000, 96_000)) {
            val song = song(rate, 30)
            val (tempoKey, beats) = answers(song, rate, song.size)
            assertEquals("$rate Hz", 120.0, tempoKey!!.bpm, 0.5)
            assertEquals("$rate Hz", "A major", tempoKey.key)
            assertEquals("$rate Hz", "A major", beats!!.key)
            assertEquals("$rate Hz", 60.0, beats.beats.size.toDouble(), 2.0)
            for (block in listOf(1, 333, 4096, 4097, 100_000)) {
                val (sameTempoKey, sameBeats) = answers(song, rate, block)
                assertEquals("$rate Hz in blocks of $block", tempoKey, sameTempoKey)
                assertArrayEquals("$rate Hz in blocks of $block", beats.beats, sameBeats!!.beats, 0.0)
            }
        }
    }

    @Test
    fun aSongOverTenMinutesGivesTheAnswersOfItsMiddle() {
        val song = song(RATE, 630)
        val window = MiddleWindow(RATE, song.size.toLong()) { open(RATE, it.toInt()) }
        for (at in song.indices step 4096) {
            val count = minOf(4096, song.size - at)
            window.push(song.copyOfRange(at, at + count), count)
        }
        val found = window.use { it.detect() }
        val start = song.size / 2 - 300 * RATE
        val middle = open(RATE, 600 * RATE).use { sound ->
            sound.push(song, start, 600 * RATE)
            sound.detect()
        }
        assertNotNull(found)
        assertEquals(middle, found)
    }

    @Test
    fun beatsThatWereStoppedCanBeAskedAgain() {
        val song = song(RATE, 30)
        open(RATE, song.size).use { sound ->
            sound.push(song, 0, song.size)
            assertNull(sound.beats { false })
            assertNotNull(sound.beats { true })
        }
    }

    @Test
    fun anErrorOfTheListenerComesThrough() {
        val song = song(RATE, 30)
        val failure = IllegalStateException("The listener failed")
        open(RATE, song.size).use { sound ->
            sound.push(song, 0, song.size)
            assertSame(failure, assertThrows(IllegalStateException::class.java) { sound.beats { throw failure } })
        }
    }

    @Test
    fun aSoundWithoutMemoryIsAnError() {
        assertThrows(OutOfMemoryError::class.java) { EssentiaSound(native!!, RATE, Long.MAX_VALUE / 8) }
    }

    private companion object {
        const val RATE = 44_100
        val CHORD_HZ = listOf(220.0, 277.18, 329.63, 440.0)
    }
}
