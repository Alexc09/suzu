package dev.musicplayer.music_player.analysis.job

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AnalysisJobPlanTest {
    private val empty = AnalysisJobState()

    @Test
    fun addingToAnEmptyQueueStartsARunAndSkipsKnownSongs() {
        val state = AnalysisJobPlan.add(
            empty.copy(failed = setOf(3L), doneCount = 5, totalCount = 5),
            ids = listOf(1L, 2L, 2L, 3L, 4L),
            waitingResults = setOf(4L),
            onlyWhileCharging = false,
        )
        assertEquals(listOf(1L, 2L), state.pending)
        assertEquals(0, state.doneCount)
        assertEquals(2, state.totalCount)
        assertEquals(false, state.onlyWhileCharging)
    }

    @Test
    fun addingDuringARunKeepsItsCountsAndSkipsWaitingSongs() {
        val running = empty.copy(pending = listOf(7L), doneCount = 3, totalCount = 4)
        val state = AnalysisJobPlan.add(running, listOf(7L, 8L), emptySet(), onlyWhileCharging = true)
        assertEquals(listOf(7L, 8L), state.pending)
        assertEquals(3, state.doneCount)
        assertEquals(5, state.totalCount)
    }

    @Test
    fun finishingCountsTheSongAndRemembersFailures() {
        val running = empty.copy(pending = listOf(1L, 2L), totalCount = 2)
        val afterOk = AnalysisJobPlan.finished(running, 1L, hasFailed = false)
        val afterFail = AnalysisJobPlan.finished(afterOk, 2L, hasFailed = true)
        assertEquals(listOf(2L), afterOk.pending)
        assertEquals(emptyList<Long>(), afterFail.pending)
        assertEquals(2, afterFail.doneCount)
        assertEquals(setOf(2L), afterFail.failed)
    }

    @Test
    fun aSongCancelledMeanwhileDoesNotCount() {
        val cancelled = AnalysisJobPlan.cancel(empty.copy(pending = listOf(1L), totalCount = 1))
        assertEquals(cancelled, AnalysisJobPlan.finished(cancelled, 1L, hasFailed = false))
    }

    @Test
    fun pausingStopsTheNextSongAndTheSchedule() {
        val paused = empty.copy(pending = listOf(1L), isPaused = true)
        assertNull(AnalysisJobPlan.next(paused))
        assertEquals(AnalysisSchedule.None, AnalysisJobPlan.schedule(paused))
        assertEquals(1L, AnalysisJobPlan.next(paused.copy(isPaused = false)))
    }

    @Test
    fun scheduleFollowsTheChargingRule() {
        assertEquals(AnalysisSchedule.None, AnalysisJobPlan.schedule(empty))
        val waiting = empty.copy(pending = listOf(1L))
        assertEquals(AnalysisSchedule.Run(requiresCharging = true), AnalysisJobPlan.schedule(waiting))
        assertEquals(
            AnalysisSchedule.Run(requiresCharging = false),
            AnalysisJobPlan.schedule(waiting.copy(onlyWhileCharging = false)),
        )
    }

    @Test
    fun scheduledWorkIsKeptUnlessTheChargingRuleChanged() {
        val run = AnalysisSchedule.Run(requiresCharging = true)
        assertEquals(EnqueuePolicy.KEEP, AnalysisJobPlan.enqueuePolicy(true, run))
        assertEquals(EnqueuePolicy.REPLACE, AnalysisJobPlan.enqueuePolicy(false, run))
        assertEquals(EnqueuePolicy.REPLACE, AnalysisJobPlan.enqueuePolicy(null, run))
    }

    @Test
    fun activityTellsRunningFromWaitingForCharging() {
        val waiting = empty.copy(pending = listOf(1L))
        assertEquals(JobActivity.IDLE, AnalysisJobPlan.activity(empty, isWorkRunning = false))
        assertEquals(JobActivity.WAITING_FOR_CHARGING, AnalysisJobPlan.activity(waiting, isWorkRunning = false))
        assertEquals(JobActivity.RUNNING, AnalysisJobPlan.activity(waiting, isWorkRunning = true))
        assertEquals(JobActivity.RUNNING, AnalysisJobPlan.activity(waiting.copy(onlyWhileCharging = false), false))
        assertEquals(JobActivity.PAUSED, AnalysisJobPlan.activity(waiting.copy(isPaused = true), true))
    }
}
