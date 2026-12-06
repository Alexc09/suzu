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
    fun `a full analysis shows the song being analysed now, with Home's run counts`() {
        val twoDone = listOf(1L, 2L).fold(add(AnalysisJobState(), 1, 2, 3, 4, 5)) { state, id ->
            AnalysisJobPlan.finished(state, id, hasFailed = id == 2L)
        }
        assertEquals(AnalysisNotification.Progress(done = 2, total = 5, isFillIn = false), AnalysisNotification.progressOf(twoDone))
        assertEquals(3, AnalysisNotification.progressOf(twoDone)!!.song)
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
