package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.ModelsMissingException
import java.util.concurrent.CancellationException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ChordJobsTest {
    private val events = ArrayList<ChordEvent>()
    private val analysed = ArrayList<Long>()
    private var scheduled = 0
    private var work: (ChordRequest, (Double) -> Unit, () -> Boolean) -> SongChords = { _, _, _ -> none }
    private val none = SongChords(emptyList(), emptyList(), null, false)
    private val jobs = ChordJobs(
        { scheduled++ },
        { request, _, onProgress, isCancelled ->
            analysed.add(request.songId)
            work(request, onProgress, isCancelled)
        },
    ).also { it.listener = { event -> events.add(event) } }

    private fun song(id: Long, model: ChordModel = ChordModel.FAST) = ChordRequest(id, "content://song/$id", model)

    @Test
    fun songsRunInOrderAndTheSameOneOnce() {
        jobs.add(song(1))
        jobs.add(song(2))
        jobs.add(song(1))
        assertTrue(jobs.isBusy.value)
        jobs.runAll { false }
        assertEquals(listOf(1L, 2L), analysed)
        assertEquals(2, events.filterIsInstance<ChordEvent.Finished>().size)
        assertFalse(jobs.isBusy.value)
    }

    @Test
    fun aCancelledSongSendsNothingMore() {
        work = { request, onProgress, isCancelled ->
            onProgress(0.5)
            jobs.cancel(request.songId)
            onProgress(0.6)
            if (isCancelled()) throw CancellationException()
            none
        }
        jobs.add(song(1))
        jobs.runAll { false }
        assertEquals(listOf(ChordEvent.Progress(song(1), 0.5)), events)
        assertFalse(jobs.isBusy.value)
    }

    @Test
    fun fastGoesBeforeDetailedWhichThenGoesOn() {
        var isFirstRun = true
        work = { request, _, isCancelled ->
            if (request.songId == 1L && isFirstRun) {
                isFirstRun = false
                assertFalse(isCancelled())
                jobs.add(song(2, ChordModel.DETAILED))
                assertFalse(isCancelled())
                jobs.add(song(3))
                jobs.add(song(4))
                if (isCancelled()) throw CancellationException()
            }
            assertFalse(isCancelled())
            none
        }
        jobs.add(song(1, ChordModel.DETAILED))
        jobs.runAll { false }
        assertEquals(listOf(1L, 3L, 4L, 1L, 2L), analysed)
        assertEquals(4, events.filterIsInstance<ChordEvent.Finished>().size)
        assertFalse(jobs.isBusy.value)
    }

    @Test
    fun aStoppedSongRunsAgain() {
        var isStopped = false
        work = { _, _, isCancelled ->
            isStopped = true
            if (isCancelled()) throw CancellationException()
            none
        }
        jobs.add(song(1))
        jobs.runAll { isStopped }
        assertTrue(jobs.isBusy.value)
        work = { _, _, _ -> none }
        jobs.runAll { false }
        assertEquals(listOf<ChordEvent>(ChordEvent.Finished(song(1), none)), events)
    }

    @Test
    fun failuresSayWhy() {
        work = { request, _, _ -> if (request.songId == 1L) throw ModelsMissingException("no file") else throw OutOfMemoryError() }
        jobs.add(song(1))
        jobs.add(song(2))
        jobs.runAll { false }
        assertEquals(
            listOf(ChordEvent.Failed(song(1), ChordFailure.MODEL_MISSING), ChordEvent.Failed(song(2), ChordFailure.NOT_ENOUGH_MEMORY)),
            events,
        )
    }

    @Test
    fun aResultNobodyHeardIsSentWhenAskedAgain() {
        val listener = jobs.listener
        jobs.listener = null
        jobs.add(song(1))
        jobs.runAll { false }
        jobs.listener = listener
        jobs.add(song(1))
        assertEquals(1, analysed.size)
        assertEquals(listOf<ChordEvent>(ChordEvent.Finished(song(1), none)), events)
    }

    @Test
    fun aStoppedSongKeepsWhatItHasForTheNextRun() {
        val given = ArrayList<UnfinishedSong>()
        var isStopped = false
        val jobs = ChordJobs({}, { _, unfinished, _, isCancelled ->
            given.add(unfinished)
            if (given.size == 1) isStopped = true
            if (isCancelled()) throw CancellationException()
            none
        })
        jobs.add(song(1, ChordModel.DETAILED))
        jobs.runAll { isStopped }
        assertTrue(jobs.isBusy.value)
        isStopped = false
        jobs.runAll { isStopped }
        assertEquals(2, given.size)
        assertTrue(given[0] === given[1])
        assertFalse(jobs.isBusy.value)
    }

    @Test
    fun fastOfTheSameSongPausesItsDetailedWhichGoesOnWhereItWas() {
        val given = ArrayList<UnfinishedSong>()
        lateinit var jobs: ChordJobs
        jobs = ChordJobs({}, { request, unfinished, onProgress, isCancelled ->
            if (request.model == ChordModel.DETAILED) {
                given.add(unfinished)
                if (given.size == 1) {
                    onProgress(0.4)
                    jobs.add(song(1))
                    if (isCancelled()) throw CancellationException()
                }
                onProgress(0.4)
                onProgress(0.7)
            }
            none
        }).also { it.listener = { event -> events.add(event) } }
        jobs.add(song(1, ChordModel.DETAILED))
        jobs.runAll { false }
        assertTrue(given[0] === given[1])
        assertEquals(
            listOf(
                ChordEvent.Progress(song(1, ChordModel.DETAILED), 0.4),
                ChordEvent.Finished(song(1), none),
                ChordEvent.Progress(song(1, ChordModel.DETAILED), 0.7),
                ChordEvent.Finished(song(1, ChordModel.DETAILED), none),
            ),
            events,
        )
    }

    @Test
    fun onlyDetailedChordsAreLongWork() {
        jobs.add(song(1))
        assertFalse(jobs.hasLongWork.value)
        jobs.add(song(2, ChordModel.DETAILED))
        assertTrue(jobs.hasLongWork.value)
        jobs.cancel(2)
        assertFalse(jobs.hasLongWork.value)
    }
}
