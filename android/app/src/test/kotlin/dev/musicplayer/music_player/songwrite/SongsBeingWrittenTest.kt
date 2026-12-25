package dev.musicplayer.music_player.songwrite

import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.chords.AnalyseChords
import dev.musicplayer.music_player.analysis.chords.ChordEvent
import dev.musicplayer.music_player.analysis.chords.ChordJobs
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.ChordRequest
import dev.musicplayer.music_player.analysis.chords.SongChords
import dev.musicplayer.music_player.analysis.chords.afterWrites
import java.io.IOException
import java.util.concurrent.CancellationException
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class SongsBeingWrittenTest {
    private val beingWritten = SongsBeingWritten()

    @Test
    fun waitsForTheLastWriteOfThatSongOnly() {
        val hasWaited = CountDownLatch(1)
        lateinit var reader: Thread
        beingWritten.during(7) {
            beingWritten.waitFor(8) { false }
            beingWritten.during(7) {
                reader = thread {
                    beingWritten.waitFor(7) { false }
                    hasWaited.countDown()
                }
            }
            assertFalse(hasWaited.await(300, TimeUnit.MILLISECONDS))
        }
        assertTrue(hasWaited.await(5, TimeUnit.SECONDS))
        reader.join()
    }

    @Test
    fun aFailedWriteLetsGoAndACancelledWaitEnds() {
        assertThrows(IOException::class.java) { beingWritten.during(7) { throw IOException("full") } }
        beingWritten.waitFor(7) { false }
        beingWritten.during(7) { assertThrows(CancellationException::class.java) { beingWritten.waitFor(7) { true } } }
    }

    /** A write empties the file first. The chords of what is there meanwhile must not come out, nor a failure. */
    @Test
    fun chordsStartAgainFromTheWholeNewFile() {
        for (halfFile in listOf("", "whole")) {
            val events = CopyOnWriteArrayList<ChordEvent>()
            val file = object { @Volatile var sound = "whole old" }
            val begun = CountDownLatch(1)
            val analyse: AnalyseChords = { _, _, _, _, isCancelled ->
                val opened = file.sound
                if (opened.isEmpty()) throw AudioDecodeException("no audio track")
                if (opened == "whole old") {
                    begun.countDown()
                    while (!isCancelled()) Thread.sleep(1)
                    throw CancellationException()
                }
                chordsOf(opened)
            }
            val waiting = analyse.afterWrites(beingWritten)
            val jobs = ChordJobs({}, { request, unfinished, onProgress, isCancelled ->
                waiting(request.uri, request.model, unfinished, onProgress, isCancelled)
            })
            jobs.listener = { events += it }
            val request = ChordRequest(107, "content://media/external/audio/media/7", ChordModel.DETAILED)
            jobs.add(request)
            val worker = thread { jobs.runAll { false } }
            assertTrue(begun.await(5, TimeUnit.SECONDS))
            TellSongWork(SongFileUsers.None, beingWritten) { jobs.songFilesChanged(listOf(it)) }.whileOff(7) {
                file.sound = halfFile
                Thread.sleep(300)
                file.sound = "whole new file"
            }
            worker.join(5_000)
            assertEquals("file: '$halfFile'", listOf<ChordEvent>(ChordEvent.Finished(request, chordsOf("whole new file"))), events.toList())
        }
    }

    private fun chordsOf(sound: String) = SongChords(emptyList(), listOf(sound.length.toLong()), null, false)
}
