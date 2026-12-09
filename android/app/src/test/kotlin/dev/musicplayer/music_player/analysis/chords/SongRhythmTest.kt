package dev.musicplayer.music_player.analysis.chords

import kotlin.math.PI
import kotlin.math.ln
import kotlin.math.sin
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SongRhythmTest {
    @Test
    fun tellsTheNetworkWhereTheBeatsAre() {
        val rhythm = SongRhythm(doubleArrayOf(1.0, 2.0, 3.0), doubleArrayOf(2.0), 9, true)
        val rows = rhythm.beatFeatures(start = 25, frames = 50)
        fun row(frame: Int) = rows.copyOfRange(frame * SongRhythm.BEAT_FEATURES, (frame + 1) * SongRhythm.BEAT_FEATURES)
        fun far(seconds: Double) = (ln(1 + seconds) / ln(9.0)).toFloat()
        // Frame 12 is centred at 1.5 s: half way between two beats, before the only downbeat.
        assertArrayEquals(floatArrayOf(0f, 0f, 0f, -1f, 0f, 0f, far(0.5), far(0.5), 1f, far(0.5), 1f), row(12), 1e-5f)
        // Frame 25 starts at 2 s, on a beat and the downbeat.
        assertArrayEquals(floatArrayOf(1f, 1f), row(25).copyOf(2), 0f)
        assertEquals(sin(2 * PI * 0.02).toFloat(), row(25)[2], 1e-5f)
        assertEquals(1f, row(0)[0], 0f)
    }

    @Test
    fun theKeyIsOneOf24() {
        val keys = SongRhythm(DoubleArray(0), DoubleArray(0), 9, true).keyFeatures(2)
        assertEquals(listOf(21, 24, 25 + 21, 25 + 24), keys.indices.filter { keys[it] == 1f })
        assertEquals("A minor has C major's notes", 0, SongRhythm(DoubleArray(0), DoubleArray(0), 9, true).majorTonic)
        assertTrue(SongRhythm(DoubleArray(0), DoubleArray(0), null, false).keyFeatures(2).all { it == 0f })
    }

    @Test
    fun barsStartWhereTheNotesChange() {
        val rate = FastChords.SAMPLE_RATE
        val beats = DoubleArray(24) { 0.25 + it * 0.5 }
        // The note changes at every 4th beat, from the third one on.
        val pitches = doubleArrayOf(220.0, 293.66, 329.63, 261.63, 349.23, 392.0, 246.94)
        val sound = FloatArray(rate * 13) { i ->
            val change = ((i.toDouble() / rate - beats[2]) / 2 + 1).toInt().coerceIn(0, 6)
            (0.3 * sin(2 * PI * pitches[change] * i / rate)).toFloat()
        }
        val notes = NoteTable(NoteTable.DOWNBEAT_HOP)
        notes.push(sound, sound.size)
        notes.finish()
        assertArrayEquals(beats.filterIndexed { i, _ -> i % 4 == 2 }.toDoubleArray(), SongRhythm.guessDownbeats(beats, notes), 0.0)
    }
}
