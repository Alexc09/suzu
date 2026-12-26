package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.ModelsMissingException
import java.io.IOException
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
    private var scheduleError: Throwable? = null
    private var work: (ChordRequest, (Double) -> Unit, () -> Boolean) -> SongChords = { _, _, _ -> none }
    private val none = SongChords(emptyList(), emptyList(), null, false)
    private val jobs = ChordJobs(
        { onFailure ->
            scheduled++
            scheduleError?.let(onFailure)
        },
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
    fun everySongFinishedWhileTheAppWasClosedIsHandedOverOnceWhenItIsBack() {
        jobs.add(song(1, ChordModel.DETAILED))
        jobs.add(song(2, ChordModel.DETAILED))
        jobs.add(song(2))
        jobs.listener = null
        jobs.runAll { false }
        val finished = listOf(song(2), song(1, ChordModel.DETAILED), song(2, ChordModel.DETAILED)).map { ChordEvent.Finished(it, none) }
        jobs.listener = { event -> events.add(event) }
        assertEquals(finished, events)
        jobs.listener = null
        jobs.listener = { event -> events.add(event) }
        assertEquals(finished, events)
        assertEquals(3, analysed.size)
    }

    @Test
    fun aCancelledSongFinishedWhileTheAppWasClosedIsNotHandedOver() {
        jobs.listener = null
        jobs.add(song(1))
        jobs.runAll { false }
        jobs.cancel(1)
        jobs.listener = { event -> events.add(event) }
        assertEquals(emptyList<ChordEvent>(), events)
    }

    @Test
    fun onlyTheLast200ResultsAreKept() {
        jobs.listener = null
        for (id in 1L..203L) jobs.add(song(id))
        jobs.runAll { false }
        jobs.listener = { event -> events.add(event) }
        assertEquals((4L..203L).toList(), events.map { it.request.songId })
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

    private fun status(id: Long, title: String, model: ChordModel, state: ChordJobState, percent: Int = 0) =
        ChordJobStatus(id, title, model, state, percent)

    @Test
    fun fastChordsHaveAStatusToo() {
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.FAST, "Paper Lanterns"))
        assertEquals(listOf(status(1, "Paper Lanterns", ChordModel.FAST, ChordJobState.WAITING)), jobs.status.value.jobs)
        jobs.cancel(1)
        assertEquals(emptyList<ChordJobStatus>(), jobs.status.value.jobs)
    }

    @Test
    fun fastThenDetailedOfTheSameSongKeepsAStatusThatSwitchesModel() {
        val seen = ArrayList<List<ChordJobStatus>>()
        work = { _, onProgress, _ ->
            onProgress(0.4)
            seen.add(jobs.status.value.jobs)
            none
        }
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.DETAILED, "Paper Lanterns"))
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.FAST, "Paper Lanterns"))
        val statuses = ArrayList<List<ChordJobStatus>>()
        events.clear()
        jobs.listener = { event -> statuses.add(jobs.status.value.jobs); events.add(event) }
        jobs.runAll { false }
        assertEquals(
            listOf(
                listOf(
                    status(1, "Paper Lanterns", ChordModel.FAST, ChordJobState.RUNNING, 40),
                    status(1, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.WAITING),
                ),
                listOf(status(1, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.RUNNING, 40)),
            ),
            seen,
        )
        // Between the two models (when Fast's chords are sent) Detailed is already there, never nothing.
        val fastFinished = events.indexOfFirst { it is ChordEvent.Finished && it.request.model == ChordModel.FAST }
        assertEquals(listOf(status(1, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.WAITING)), statuses[fastFinished])
        assertEquals(emptyList<ChordJobStatus>(), jobs.status.value.jobs)
    }

    @Test
    fun theStatusHasEverySongInTheOrderTheyRun() {
        val seen = ArrayList<List<ChordJobStatus>>()
        work = { _, onProgress, _ ->
            onProgress(0.4)
            seen.add(jobs.status.value.jobs)
            onProgress(0.405)
            seen.add(jobs.status.value.jobs)
            none
        }
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.DETAILED, "Paper Lanterns"))
        jobs.add(ChordRequest(2, "content://song/2", ChordModel.DETAILED, "Night Ferry"))
        jobs.add(ChordRequest(3, "content://song/3", ChordModel.FAST, "Glass River"))
        jobs.add(ChordRequest(2, "content://song/2", ChordModel.FAST, "Night Ferry"))
        val lanterns = status(1, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.WAITING)
        val ferry = status(2, "Night Ferry", ChordModel.DETAILED, ChordJobState.WAITING)
        val ferryFast = status(2, "Night Ferry", ChordModel.FAST, ChordJobState.WAITING)
        val river = status(3, "Glass River", ChordModel.FAST, ChordJobState.WAITING)
        // Fast songs go first.
        assertEquals(listOf(river, ferryFast, lanterns, ferry), jobs.status.value.jobs)
        jobs.runAll { false }
        fun running(job: ChordJobStatus) = job.copy(state = ChordJobState.RUNNING, percent = 40)
        assertEquals(
            listOf(
                listOf(running(river), ferryFast, lanterns, ferry),
                listOf(running(river), ferryFast, lanterns, ferry),
                listOf(running(ferryFast), lanterns, ferry),
                listOf(running(ferryFast), lanterns, ferry),
                listOf(running(lanterns), ferry),
                listOf(running(lanterns), ferry),
                listOf(running(ferry)),
                listOf(running(ferry)),
            ),
            seen,
        )
        assertEquals(emptyList<ChordJobStatus>(), jobs.status.value.jobs)
    }

    @Test
    fun detailedPausedByFastOfAnotherSongStaysInTheStatusWithItsPercent() {
        val seen = ArrayList<List<ChordJobStatus>>()
        var isFirstRun = true
        work = { request, onProgress, isCancelled ->
            if (request.model == ChordModel.DETAILED && isFirstRun) {
                isFirstRun = false
                onProgress(0.4)
                jobs.add(ChordRequest(2, "content://song/2", ChordModel.FAST, "Night Ferry"))
                if (isCancelled()) throw CancellationException()
            }
            onProgress(0.5)
            seen.add(jobs.status.value.jobs)
            none
        }
        jobs.add(ChordRequest(1, "content://song/1", ChordModel.DETAILED, "Paper Lanterns"))
        jobs.runAll { false }
        assertEquals(
            listOf(
                listOf(
                    status(2, "Night Ferry", ChordModel.FAST, ChordJobState.RUNNING, 50),
                    status(1, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.PAUSED, 40),
                ),
                listOf(status(1, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.RUNNING, 50)),
            ),
            seen,
        )
    }

    @Test
    fun aRunCountsItsDoneSongsUntilNothingIsLeft() {
        val done = ArrayList<Int>()
        work = { request, _, _ ->
            done.add(jobs.status.value.done)
            if (request.songId == 2L) throw ModelsMissingException("no file")
            none
        }
        jobs.add(song(1))
        jobs.add(song(2))
        jobs.add(song(3))
        jobs.runAll { false }
        // A failed song counts as done too.
        assertEquals(listOf(0, 1, 2), done)
        assertEquals(ChordRun.NONE, jobs.status.value)
        jobs.add(song(4))
        assertEquals(0, jobs.status.value.done)
    }

    /** Song [id] with the address the app gives it. */
    private fun librarySong(id: Long, model: ChordModel) = ChordRequest(id + 100, "content://media/external/audio/media/$id", model)

    @Test
    fun aSongWhoseFileChangesTwiceStartsAgainEachTimeAndOnlyTheLastResultCounts() {
        for (model in ChordModel.entries) {
            events.clear()
            val given = ArrayList<UnfinishedSong>()
            val results = List(3) { SongChords(emptyList(), listOf(it.toLong()), null, false) }
            lateinit var jobs: ChordJobs
            jobs = ChordJobs({}, { _, unfinished, onProgress, isCancelled ->
                given += unfinished
                onProgress(0.5)
                if (given.size < 3) jobs.songFilesChanged(listOf(7))
                assertEquals(given.size < 3, isCancelled())
                onProgress(0.6)
                // The second try got to its end before it was told to stop.
                if (given.size == 1) throw CancellationException()
                results[given.size - 1]
            })
            jobs.listener = { events += it }
            jobs.add(librarySong(7, model))
            jobs.runAll { false }
            assertEquals(3, given.toSet().size)
            assertEquals(listOf(0.5, 0.5, 0.5, 0.6), events.filterIsInstance<ChordEvent.Progress>().map { it.done })
            assertEquals(listOf(results[2]), events.filterIsInstance<ChordEvent.Finished>().map { it.chords })
            assertFalse(jobs.isBusy.value)
        }
    }

    @Test
    fun aSongThatCannotBeReadWhileItIsWrittenOverHasNotFailed() {
        work = { _, _, _ ->
            if (analysed.size == 1) {
                jobs.songFilesChanged(listOf(7))
                throw IllegalStateException("half a file")
            }
            none
        }
        jobs.add(librarySong(7, ChordModel.FAST))
        jobs.runAll { false }
        assertEquals(listOf<ChordEvent>(ChordEvent.Finished(librarySong(7, ChordModel.FAST), none)), events)
    }

    @Test
    fun aPausedSongWhoseFileChangesForgetsWhatItHad() {
        val given = ArrayList<UnfinishedSong>()
        val jobs = ChordJobs({}, { _, unfinished, _, isCancelled ->
            given += unfinished
            if (isCancelled()) throw CancellationException()
            none
        })
        jobs.add(librarySong(7, ChordModel.DETAILED))
        var asked = 0
        // Stopped once the song has begun.
        jobs.runAll { asked++ > 0 }
        jobs.songFilesChanged(listOf(7))
        jobs.runAll { false }
        assertEquals(2, given.toSet().size)
    }

    @Test
    fun aChangeAfterTheEndOrOfAnotherSongDisturbsNothing() {
        work = { _, _, isCancelled ->
            jobs.songFilesChanged(listOf(8, 107))
            assertFalse(isCancelled())
            none
        }
        jobs.add(librarySong(7, ChordModel.DETAILED))
        jobs.runAll { false }
        jobs.songFilesChanged(listOf(7))
        jobs.runAll { false }
        assertEquals(1, analysed.size)
        assertEquals(1, events.size)
        assertFalse(jobs.isBusy.value)
    }

    @Test
    fun songsThatNobodyWillWorkOnHaveFailed() {
        scheduleError = IOException("No space left")
        jobs.add(song(1))
        assertEquals(listOf<ChordEvent>(ChordEvent.Failed(song(1), ChordFailure.OTHER)), events)
        assertFalse(jobs.isBusy.value)

        // Asked for once more, now with room; the worker at it takes also a song that could not be scheduled.
        scheduleError = null
        work = { request, _, _ ->
            if (request.songId == 1L) {
                scheduleError = IOException("No space left")
                jobs.add(song(2))
            }
            none
        }
        jobs.add(song(1))
        jobs.runAll { false }
        assertEquals(listOf(1L, 2L), analysed)
        assertEquals(2, events.filterIsInstance<ChordEvent.Finished>().size)
        assertEquals(3, events.size)
    }
}
