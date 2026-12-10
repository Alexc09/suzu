package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.ModelsMissingException
import java.util.concurrent.CancellationException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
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
    fun fastChordsHaveAStatusToo() {
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.FAST, "Paper Lanterns"))
        assertEquals(ChordStatus(1, "Paper Lanterns", ChordModel.FAST, percent = 0, othersWaiting = 0), jobs.status.value)
        jobs.cancel(1)
        assertNull(jobs.status.value)
    }

    @Test
    fun fastThenDetailedOfTheSameSongKeepsOneStatusThatSwitchesModel() {
        val seen = ArrayList<ChordStatus?>()
        work = { _, onProgress, _ ->
            onProgress(0.4)
            seen.add(jobs.status.value)
            none
        }
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.DETAILED, "Paper Lanterns"))
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.FAST, "Paper Lanterns"))
        val statuses = ArrayList<ChordStatus?>()
        events.clear()
        jobs.listener = { event -> statuses.add(jobs.status.value); events.add(event) }
        jobs.runAll { false }
        assertEquals(
            listOf(
                ChordStatus(1, "Paper Lanterns", ChordModel.FAST, 40, othersWaiting = 0),
                ChordStatus(1, "Paper Lanterns", ChordModel.DETAILED, 40, othersWaiting = 0),
            ),
            seen,
        )
        // Between the two models (when Fast's chords are sent) the status is already Detailed's, never null.
        val fastFinished = events.indexOfFirst { it is ChordEvent.Finished && it.request.model == ChordModel.FAST }
        assertEquals(ChordStatus(1, "Paper Lanterns", ChordModel.DETAILED, 0, othersWaiting = 0), statuses[fastFinished])
        assertNull(jobs.status.value)
    }

    @Test
    fun theStatusFollowsTheSongAtWorkAndCountsTheOtherSongs() {
        val seen = ArrayList<ChordStatus?>()
        work = { _, onProgress, _ ->
            onProgress(0.4)
            seen.add(jobs.status.value)
            onProgress(0.405)
            seen.add(jobs.status.value)
            none
        }
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.DETAILED, "Paper Lanterns"))
        jobs.add(ChordRequest(2, "content://song/2", ChordModel.DETAILED, "Night Ferry"))
        jobs.add(ChordRequest(3, "content://song/3", ChordModel.FAST, "Glass River"))
        jobs.add(ChordRequest(2, "content://song/2", ChordModel.FAST, "Night Ferry"))
        // Fast songs go first; song 2 waits for both models but is one song.
        assertEquals(ChordStatus(3, "Glass River", ChordModel.FAST, 0, othersWaiting = 2), jobs.status.value)
        jobs.runAll { false }
        assertEquals(
            listOf(
                ChordStatus(3, "Glass River", ChordModel.FAST, 40, othersWaiting = 2),
                ChordStatus(3, "Glass River", ChordModel.FAST, 40, othersWaiting = 2),
                ChordStatus(2, "Night Ferry", ChordModel.FAST, 40, othersWaiting = 1),
                ChordStatus(2, "Night Ferry", ChordModel.FAST, 40, othersWaiting = 1),
                ChordStatus(1, "Paper Lanterns", ChordModel.DETAILED, 40, othersWaiting = 1),
                ChordStatus(1, "Paper Lanterns", ChordModel.DETAILED, 40, othersWaiting = 1),
                ChordStatus(2, "Night Ferry", ChordModel.DETAILED, 40, othersWaiting = 0),
                ChordStatus(2, "Night Ferry", ChordModel.DETAILED, 40, othersWaiting = 0),
            ),
            seen,
        )
        assertNull(jobs.status.value)
    }
}
