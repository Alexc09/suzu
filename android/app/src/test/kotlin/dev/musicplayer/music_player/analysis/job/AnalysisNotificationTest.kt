package dev.musicplayer.music_player.analysis.job

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AnalysisNotificationTest {
    @Test
    fun `the notification names the song being analysed now, out of the run's full analyses`() {
        val state = AnalysisJobState(pending = listOf(4L, 5L, 6L), doneCount = 2, totalCount = 5)
        val progress = AnalysisNotification.progressOf(state)!!
        assertEquals(3, progress.song)
        assertEquals(2, progress.done)
        assertEquals(5, progress.total)
    }

    @Test
    fun `songs added mid-run grow the total, as on Home`() {
        val start = AnalysisJobPlan.add(AnalysisJobState(), listOf(1L, 2L), emptySet(), onlyWhileCharging = true)
        val oneDone = AnalysisJobPlan.finished(start, 1L, hasFailed = false)
        val grown = AnalysisJobPlan.add(oneDone, listOf(3L, 4L), emptySet(), onlyWhileCharging = true)
        assertEquals(AnalysisNotification.Progress(done = 1, total = 4), AnalysisNotification.progressOf(grown))
    }

    @Test
    fun `fill-ins alone show no song count`() {
        val state = AnalysisJobState(pending = listOf(7L), fillIn = mapOf(7L to 1), doneCount = 3, totalCount = 3)
        assertNull(AnalysisNotification.progressOf(state))
        assertNull(AnalysisNotification.progressOf(AnalysisJobState(pending = listOf(7L), fillIn = mapOf(7L to 1))))
    }
}
