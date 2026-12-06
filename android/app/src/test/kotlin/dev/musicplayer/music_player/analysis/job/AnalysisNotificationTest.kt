package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.SongPart
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AnalysisNotificationTest {
    private fun add(state: AnalysisJobState, vararg ids: Long) =
        AnalysisJobPlan.add(state, ids.toList(), emptySet(), onlyWhileCharging = true)

    private fun addTempoKey(state: AnalysisJobState, vararg ids: Long) =
        AnalysisJobPlan.addFillIn(state, emptyList(), ids.toList(), emptyList(), emptySet(), onlyWhileCharging = true)

    @Test
    fun `before the library count is known, a full analysis shows this run's counts`() {
        val twoDone = listOf(1L, 2L).fold(add(AnalysisJobState(), 1, 2, 3, 4, 5)) { state, id ->
            AnalysisJobPlan.finished(state, id, hasFailed = id == 2L)
        }
        assertEquals(AnalysisNotification.Progress(done = 2, total = 5, isFillIn = false), AnalysisNotification.progressOf(twoDone))
    }

    @Test
    fun `with the library count, a full analysis shows Home's library-wide counts`() {
        // 72 songs analysed earlier; 3 new songs found, the first is done.
        val library = AnalysisJobState(librarySongCount = 75)
        val oneDone = AnalysisJobPlan.finished(add(library, 101, 102, 103), 101L, hasFailed = false)
        val progress = AnalysisNotification.progressOf(oneDone)
        assertEquals(AnalysisNotification.Progress(done = 73, total = 75, isFillIn = false), progress)
    }

    @Test
    fun `the library count never makes done negative or above the total`() {
        val stale = add(AnalysisJobState(librarySongCount = 2), 1, 2, 3)
        assertEquals(AnalysisNotification.Progress(0, 2, isFillIn = false), AnalysisNotification.progressOf(stale))
    }

    @Test
    fun `fill-ins keep their own run's counts even with the library count`() {
        val state = addTempoKey(AnalysisJobState(librarySongCount = 75), 7, 8, 9)
        assertEquals(AnalysisNotification.Progress(0, 3, isFillIn = true), AnalysisNotification.progressOf(state))
    }

    @Test
    fun `cancel keeps the library count`() {
        assertEquals(75, AnalysisJobPlan.cancel(add(AnalysisJobState(librarySongCount = 75), 1)).librarySongCount)
    }

    @Test
    fun `songs added mid-run grow the total`() {
        val oneDone = AnalysisJobPlan.finished(add(AnalysisJobState(), 1, 2), 1L, hasFailed = false)
        assertEquals(AnalysisNotification.Progress(1, 4, isFillIn = false), AnalysisNotification.progressOf(add(oneDone, 3, 4)))
    }

    @Test
    fun `fill-ins have their own run, so a fill-in never shows the full analyses' count`() {
        val state = add(addTempoKey(AnalysisJobState(), 7, 8, 9), 1, 2)
        assertEquals(AnalysisNotification.Progress(0, 3, isFillIn = true), AnalysisNotification.progressOf(state))

        val fillInsDone = listOf(7L, 8L, 9L).fold(state) { s, id -> AnalysisJobPlan.finished(s, id, hasFailed = false) }
        assertEquals(AnalysisNotification.Progress(0, 2, isFillIn = false), AnalysisNotification.progressOf(fillInsDone))
    }

    @Test
    fun `a new part for a song already waiting adds no fill-in, a later batch adds to the run`() {
        val first = addTempoKey(AnalysisJobState(), 7, 8)
        val samePlusNewPart = AnalysisJobPlan.addFillIn(first, listOf(7L), emptyList(), emptyList(), emptySet(), true)
        assertEquals(2, samePlusNewPart.fillInTotalCount)
        val oneDone = AnalysisJobPlan.finished(samePlusNewPart, 7L, hasFailed = false)
        val grown = addTempoKey(oneDone, 10)
        assertEquals(AnalysisNotification.Progress(1, 3, isFillIn = true), AnalysisNotification.progressOf(grown))
    }

    @Test
    fun `a state saved before the fill-in counts existed still gives a sensible total`() {
        val old = AnalysisJobState(pending = listOf(7L, 8L), fillIn = mapOf(7L to SongPart.TEMPO_KEY.mask, 8L to SongPart.TEMPO_KEY.mask))
        assertEquals(AnalysisNotification.Progress(0, 2, isFillIn = true), AnalysisNotification.progressOf(old))
    }

    @Test
    fun `nothing waiting or paused shows no count`() {
        assertNull(AnalysisNotification.progressOf(AnalysisJobState()))
        assertNull(AnalysisNotification.progressOf(add(AnalysisJobState(), 1).copy(isPaused = true)))
    }

    @Test
    fun `cancel clears the fill-in run`() {
        val cancelled = AnalysisJobPlan.cancel(addTempoKey(AnalysisJobState(), 7))
        assertEquals(0, cancelled.fillInTotalCount)
        assertEquals(0, cancelled.fillInDoneCount)
    }
}
