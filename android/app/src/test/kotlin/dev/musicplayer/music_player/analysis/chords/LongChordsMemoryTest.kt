package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.analysis.HeapPeak
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * What the chords of a long mix keep in memory, and that doing it in pieces changes nothing. The songs are made
 * while they are read. "Kept" is the heap after a full garbage collection ([HeapPeak.live]).
 */
@RunWith(RobolectricTestRunner::class)
class LongChordsMemoryTest {
    private val context: Context = ApplicationProvider.getApplicationContext()

    /** Its network hears nothing in particular: only what is kept counts here. */
    private val detailedModel = object : DetailedModel {
        override fun tables() = neutralTables()
        override fun openNetwork() = DetailedNetwork { _, _, _, into ->
            for (f in 0 until DetailedChords.WINDOW_FRAMES) into.hear(f, detailOf(f / 50, ""), f / 50, f % 50 == 0)
        }
    }

    private fun song(minutes: Int) = MadeUpSong(context, minutes * 60, RATE, channels = 1)

    private fun keptMb(song: MadeUpSong, model: ChordModel): Long {
        val started = System.nanoTime()
        val peak = HeapPeak.of {
            val found = ChordAnalyser(song, MadeUpSong.clickFinder, detailedModel) { MadeUpSong.rootNetwork() }
                .analyse(Uri.EMPTY, model, onProgress = {}, isCancelled = { false })
            assertEquals(song.seconds * 1000L, found.chords.last().endMs)
        }
        println("LONG_CHORDS_MEMORY $model ${song.seconds / 60} min: ${peak.live} MB in ${(System.nanoTime() - started) / 1_000_000_000} s")
        return peak.live
    }

    /** With everything kept it was 43 MB more for each hour on this Java machine. */
    @Test
    fun fastChordsOfHoursKeepOnePieceOfSoundAndLittleElse() {
        val kept = keptMb(song(MIX_MINUTES), ChordModel.FAST)
        assertTrue("$kept MB", kept <= PIECE_OF_SOUND_MB + 15)
    }

    @Test
    fun detailedChordsOfHoursKeepNoMoreThanThoseOfTwelveMinutes() {
        val short = keptMb(song(minutes = 12), ChordModel.DETAILED)
        val long = keptMb(song(MIX_MINUTES), ChordModel.DETAILED)
        assertTrue("$long MB, and $short MB for 12 minutes", long <= short + 15)
    }

    /** 12 minutes in pieces, against the same with everything kept until the end: every chord and time is the same. */
    @Test
    fun piecesChangeNoFastChord() {
        val beats = DoubleArray(12 * 60 * 2) { it / 2.0 + if (it % 3 == 0) 0.01 else 0.0 }
        fun find(isInPieces: Boolean): List<SongChord> {
            val chords = FastChords()
            val network = MadeUpSong.rootNetwork()
            var pushed = 0L
            var settled = 0
            MadeUpSong(context, 12 * 60, RATE, channels = 1).decode(Uri.EMPTY, {}, { sound, count ->
                chords.push(sound, count)
                pushed += count
                if (isInPieces) {
                    chords.listen(network)
                    // As SongBeats settles them, but more often.
                    val seconds = (pushed / RATE).toInt()
                    if (seconds / 100 > settled) {
                        settled = seconds / 100
                        chords.settle(beats.filter { it < seconds - 10 }.toDoubleArray())
                    }
                }
            })
            chords.finish()
            return chords.find(network, beats) {}
        }
        val whole = find(isInPieces = false)
        assertTrue("${whole.size} chords", whole.size > 200)
        assertEquals(whole, find(isInPieces = true))
    }

    @Test
    fun piecesChangeNoFirstBeatOfABar() {
        val beats = DoubleArray(12 * 60 * 2 - 3) { 1 + it / 2.0 }
        fun changes(isInPieces: Boolean): DoubleArray {
            val notes = NoteTable(NoteTable.DOWNBEAT_HOP)
            var pushed = 0L
            MadeUpSong(context, 12 * 60, RATE, channels = 1).decode(Uri.EMPTY, {}, { sound, count ->
                notes.push(sound, count)
                pushed += count
                val seconds = pushed.toDouble() / RATE
                if (isInPieces && pushed / count % 400 == 0L) notes.rememberBeats(beats.filter { it < seconds }.toDoubleArray())
            })
            notes.finish()
            return notes.changesAt(beats)
        }
        assertEquals(changes(isInPieces = false).toList(), changes(isInPieces = true).toList())
    }

    /** Minutes of speech, then music: the rows of the speech are gone when the first beats come. */
    @Test
    fun aLongTimeWithoutBeatsIsForgotten() {
        val notes = NoteTable(keptSeconds = 30)
        MadeUpSong(context, 180, RATE, channels = 1).decode(Uri.EMPTY, {}, { sound, count -> notes.push(sound, count) })
        val times = doubleArrayOf(20.0, 100.0, 170.0)
        notes.rememberChanges(times)
        notes.finish()
        assertEquals(listOf(0.0, 0.0), times.take(2).map(notes::change))
        assertTrue(notes.change(170.0) > 0)
        assertEquals(3, notes.changesAt(times).size)
    }

    private companion object {
        /** Long enough to see that nothing grows. Raise it to measure hours by hand. */
        const val MIX_MINUTES = 40

        /** The rate the chords are heard at, so no time goes into another one. */
        const val RATE = FastChords.SAMPLE_RATE
        const val PIECE_OF_SOUND_MB = SongBeats.PIECE_SECONDS.toLong() * RATE * Float.SIZE_BYTES / (1024 * 1024)
    }
}
