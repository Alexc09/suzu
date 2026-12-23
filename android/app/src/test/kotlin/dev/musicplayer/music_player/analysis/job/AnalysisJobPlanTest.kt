package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.SongPart
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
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
    fun analysingAgainQueuesFailedSongsAndFillInsWholeAndEndsAPause() {
        val state = empty.copy(
            pending = listOf(1L, 2L, 3L), fillIn = mapOf(2L to SongPart.LOUDNESS.mask, 3L to SongPart.LANGUAGE.mask),
            fillInTotalCount = 2, doneCount = 4, totalCount = 5, failed = setOf(5L), isPaused = true,
        )
        val again = AnalysisJobPlan.addAgain(state, listOf(1L, 2L, 4L, 5L), onlyWhileCharging = false)

        assertEquals(listOf(1L, 3L, 2L, 4L, 5L), again.pending)
        assertEquals(setOf(3L), again.fillIn.keys)
        assertEquals(1, again.fillInTotalCount)
        assertEquals(4, again.doneCount)
        assertEquals(8, again.totalCount)
        assertEquals(AnalysisSchedule.Run(requiresCharging = false), AnalysisJobPlan.schedule(again))
    }

    @Test
    fun aFailedSongAnalysedAgainIsNoLongerFailedOnceItWorksAndStaysSoWhenCancelled() {
        val again = AnalysisJobPlan.addAgain(empty.copy(failed = setOf(5L)), listOf(5L), onlyWhileCharging = false)

        assertEquals(emptySet<Long>(), AnalysisJobPlan.finished(again, 5L, hasFailed = false).failed)
        assertEquals(setOf(5L), AnalysisJobPlan.finished(again, 5L, hasFailed = true).failed)
        val cancelled = AnalysisJobPlan.cancel(again)
        assertEquals(emptyList<Long>(), AnalysisJobPlan.add(cancelled, listOf(5L), emptySet(), false).pending)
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
        val waiting = ScheduledWork(isRunning = false, startCount = 0)
        assertEquals(EnqueuePolicy.KEEP, AnalysisJobPlan.enqueuePolicy(true, run, waiting))
        assertEquals(EnqueuePolicy.KEEP, AnalysisJobPlan.enqueuePolicy(true, run, null))
        assertEquals(EnqueuePolicy.REPLACE, AnalysisJobPlan.enqueuePolicy(false, run, waiting))
        assertEquals(EnqueuePolicy.REPLACE, AnalysisJobPlan.enqueuePolicy(null, run, null))
    }

    @Test
    fun waitingWorkHeldBackByABackoffIsReplacedButRunningWorkIsKept() {
        // As seen on a Galaxy S23: work started 9 times, each start stopped early, so WorkManager
        // held the next start back by 30 s x 2^8 (over 2 hours) and opening the app kept it so.
        val run = AnalysisSchedule.Run(requiresCharging = false)
        val backedOff = ScheduledWork(isRunning = false, startCount = 9)
        assertEquals(EnqueuePolicy.REPLACE, AnalysisJobPlan.enqueuePolicy(false, run, backedOff))
        assertEquals(EnqueuePolicy.KEEP, AnalysisJobPlan.enqueuePolicy(false, run, backedOff.copy(isRunning = true)))
    }

    @Test
    fun aRunningWorkerThatFoundNoMoreSongsGetsAFollower() {
        val run = AnalysisSchedule.Run(requiresCharging = false)
        val running = ScheduledWork(isRunning = true, startCount = 1)
        assertEquals(EnqueuePolicy.APPEND, AnalysisJobPlan.enqueuePolicy(false, run, running, isWorkerEnding = true))
        assertEquals(EnqueuePolicy.KEEP, AnalysisJobPlan.enqueuePolicy(false, run, running, isWorkerEnding = false))
        assertEquals(EnqueuePolicy.KEEP, AnalysisJobPlan.enqueuePolicy(false, run, null, isWorkerEnding = true))
        assertEquals(EnqueuePolicy.REPLACE, AnalysisJobPlan.enqueuePolicy(true, run, running, isWorkerEnding = true))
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

    @Test
    fun fillInsQueueAfterFullSongsWithTheirPartsAndDoNotCountInTheRun() {
        val running = AnalysisJobPlan.add(empty, listOf(1L), emptySet(), onlyWhileCharging = false)
        val state = AnalysisJobPlan.addFillIn(
            running,
            languageIds = listOf(5L, 6L, 1L),
            tempoKeyIds = listOf(6L, 7L, 8L),
            loudnessIds = emptyList(),
            waitingResults = setOf(8L),
            onlyWhileCharging = false,
        )
        assertEquals(listOf(1L, 5L, 6L, 7L), state.pending)
        assertEquals(1, state.totalCount)
        assertEquals(3, AnalysisJobPlan.fillInCount(state))
        assertEquals(SongPart.ALL, AnalysisJobPlan.partsOf(state, 1L))
        assertEquals(setOf(SongPart.LANGUAGE), AnalysisJobPlan.partsOf(state, 5L))
        assertEquals(setOf(SongPart.LANGUAGE, SongPart.TEMPO_KEY), AnalysisJobPlan.partsOf(state, 6L))
        assertEquals(setOf(SongPart.TEMPO_KEY), AnalysisJobPlan.partsOf(state, 7L))

        val afterFillIn = AnalysisJobPlan.finished(state, 5L, hasFailed = false)
        assertEquals(0, afterFillIn.doneCount)
        assertEquals(2, AnalysisJobPlan.fillInCount(afterFillIn))
        val afterFull = AnalysisJobPlan.finished(afterFillIn, 1L, hasFailed = false)
        assertEquals(1, afterFull.doneCount)
    }

    @Test
    fun aSongWithoutALengthIsAnalysedWholeButDoesNotCountInTheRun() {
        fun ask(state: AnalysisJobState) =
            AnalysisJobPlan.addFillIn(state, listOf(5L), emptyList(), listOf(6L), emptySet(), true, lengthIds = listOf(5L, 6L))
        val state = ask(AnalysisJobPlan.add(empty, listOf(1L), emptySet(), true))
        assertEquals(listOf(1L, 5L, 6L), state.pending)
        assertEquals(1, state.totalCount)
        assertEquals(1, AnalysisJobPlan.fullCount(state))
        for (id in listOf(5L, 6L)) assertEquals(SongPart.ALL, AnalysisJobPlan.partsOf(state, id))

        // One that can't be analysed is not asked for again in this build.
        val failed = AnalysisJobPlan.finished(state, 5L, hasFailed = true)
        assertEquals(0, failed.doneCount)
        assertEquals(listOf(1L, 6L), ask(failed).pending)
    }

    @Test
    fun aSongWithoutALengthIsAnalysedWholeAlsoWhenAnotherPartOfItFailed() {
        val state = AnalysisJobPlan.addFillIn(
            empty.copy(failedParts = mapOf(5L to SongPart.LOUDNESS.mask)),
            emptyList(), emptyList(), listOf(5L), emptySet(), true, lengthIds = listOf(5L),
        )
        assertEquals(SongPart.ALL, AnalysisJobPlan.partsOf(state, 5L))
    }

    @Test
    fun addingFullSongsWhileOnlyFillInsWaitStartsANewRun() {
        val previousRun = empty.copy(doneCount = 9, totalCount = 9)
        val fillIns = AnalysisJobPlan.addFillIn(previousRun, listOf(5L), emptyList(), emptyList(), emptySet(), true)
        val state = AnalysisJobPlan.add(fillIns, listOf(1L, 5L), emptySet(), true)
        assertEquals(listOf(5L, 1L), state.pending)
        assertEquals(0, state.doneCount)
        assertEquals(1, state.totalCount)
    }

    @Test
    fun aNewPartJoinsAFillInThatIsAlreadyWaiting() {
        // Songs 5 and 6 wait for their language; then a BPM/key detector arrives.
        val languageOnly = AnalysisJobPlan.addFillIn(empty, listOf(5L, 6L), emptyList(), emptyList(), emptySet(), true)
        val state = AnalysisJobPlan.addFillIn(languageOnly, emptyList(), listOf(6L, 7L), emptyList(), emptySet(), true)
        assertEquals(listOf(5L, 6L, 7L), state.pending)
        assertEquals(setOf(SongPart.LANGUAGE), AnalysisJobPlan.partsOf(state, 5L))
        assertEquals(setOf(SongPart.LANGUAGE, SongPart.TEMPO_KEY), AnalysisJobPlan.partsOf(state, 6L))
        assertEquals(setOf(SongPart.TEMPO_KEY), AnalysisJobPlan.partsOf(state, 7L))
        assertEquals(3, AnalysisJobPlan.fillInCount(state))
    }

    @Test
    fun cancelForgetsFillInsToo() {
        val state = AnalysisJobPlan.addFillIn(empty, listOf(5L), listOf(6L), emptyList(), emptySet(), true)
        val cancelled = AnalysisJobPlan.cancel(state)
        assertEquals(emptyList<Long>(), cancelled.pending)
        assertEquals(0, AnalysisJobPlan.fillInCount(cancelled))
    }

    @Test
    fun loudnessFillInsJoinTheOtherPartsAndSkipSongsWaitingForAFullAnalysis() {
        val running = AnalysisJobPlan.add(empty, listOf(1L), emptySet(), onlyWhileCharging = true)
        val state = AnalysisJobPlan.addFillIn(
            running,
            languageIds = emptyList(),
            tempoKeyIds = listOf(6L),
            loudnessIds = listOf(1L, 5L, 6L, 8L),
            waitingResults = setOf(8L),
            onlyWhileCharging = true,
        )
        assertEquals(listOf(1L, 6L, 5L), state.pending)
        assertEquals(SongPart.ALL, AnalysisJobPlan.partsOf(state, 1L))
        assertEquals(setOf(SongPart.LOUDNESS), AnalysisJobPlan.partsOf(state, 5L))
        assertEquals(setOf(SongPart.TEMPO_KEY, SongPart.LOUDNESS), AnalysisJobPlan.partsOf(state, 6L))
        assertEquals(1, state.totalCount)
        assertEquals(2, AnalysisJobPlan.fillInCount(state))
    }

    @Test
    fun aFailedFillInIsNotDoneAndIsNotAskedForAgainInTheSameBuild() {
        // Song 5's BPM/key ran out of memory. Flutter keeps asking for it (its row is still below
        // the detector's version) every time the app opens; the job must not loop on it.
        val waiting = AnalysisJobPlan.addFillIn(empty, listOf(5L), listOf(5L), emptyList(), emptySet(), true)
        val failed = AnalysisJobPlan.finished(waiting, 5L, hasFailed = true)
        assertEquals(emptyList<Long>(), failed.pending)
        assertEquals(emptySet<Long>(), failed.failed)
        assertEquals(mapOf(5L to (SongPart.LANGUAGE.mask or SongPart.TEMPO_KEY.mask)), failed.failedParts)

        val askedAgain = AnalysisJobPlan.addFillIn(failed, listOf(5L), listOf(5L), listOf(5L), emptySet(), true)
        assertEquals(listOf(5L), askedAgain.pending)
        assertEquals(setOf(SongPart.LOUDNESS), AnalysisJobPlan.partsOf(askedAgain, 5L))
    }

    @Test
    fun onlyThePartsThatFailedAreHeldBack() {
        val waiting = AnalysisJobPlan.addFillIn(empty, listOf(5L), listOf(5L), emptyList(), emptySet(), true)
        val done = AnalysisJobPlan.finished(waiting, 5L, hasFailed = false, failedParts = SongPart.LANGUAGE.mask)
        assertEquals(mapOf(5L to SongPart.LANGUAGE.mask), done.failedParts)

        val askedAgain = AnalysisJobPlan.addFillIn(done, listOf(5L), emptyList(), emptyList(), emptySet(), true)
        assertEquals(emptyList<Long>(), askedAgain.pending)
    }

    @Test
    fun aPartThatFailsInAFullAnalysisIsHeldBackFromItsFillIn() {
        val running = AnalysisJobPlan.add(empty, listOf(1L), emptySet(), onlyWhileCharging = true)
        val done = AnalysisJobPlan.finished(running, 1L, hasFailed = false, failedParts = SongPart.TEMPO_KEY.mask)
        assertEquals(1, done.doneCount)
        assertEquals(emptySet<Long>(), done.failed)
        val askedAgain = AnalysisJobPlan.addFillIn(done, emptyList(), listOf(1L), emptyList(), emptySet(), true)
        assertEquals(emptyList<Long>(), askedAgain.pending)
    }

    @Test
    fun onlyChangedLoudnessFailuresAreTold() {
        val before = empty.copy(failed = setOf(1L), failedParts = mapOf(2L to SongPart.TEMPO_KEY.mask))
        val now = before.copy(
            failed = setOf(1L, 3L),
            failedParts = mapOf(2L to (SongPart.TEMPO_KEY.mask or SongPart.LOUDNESS.mask), 4L to SongPart.LANGUAGE.mask),
        )
        assertEquals(setOf(2L, 3L), AnalysisJobPlan.loudnessFailureChanges(before, now))
        assertEquals(emptySet<Long>(), AnalysisJobPlan.loudnessFailureChanges(now, now.copy(doneCount = 9)))
    }

    @Test
    fun aSongQueuedAgainHasNoLoudnessFailureUntilItIsDone() {
        val failed = empty.copy(failedParts = mapOf(2L to SongPart.LOUDNESS.mask))
        assertTrue(AnalysisJobPlan.hasLoudnessFailed(failed, 2L))

        val queued = AnalysisJobPlan.add(failed, listOf(2L), emptySet(), onlyWhileCharging = true)
        assertFalse(AnalysisJobPlan.hasLoudnessFailed(queued, 2L))
        assertEquals(setOf(2L), AnalysisJobPlan.loudnessFailureChanges(failed, queued))
        assertEquals(setOf(2L), AnalysisJobPlan.loudnessFailureChanges(queued, AnalysisJobPlan.cancel(queued)))

        val otherPart = AnalysisJobPlan.addFillIn(failed, listOf(2L), emptyList(), emptyList(), emptySet(), true)
        assertEquals(listOf(2L), otherPart.pending)
        assertTrue(AnalysisJobPlan.hasLoudnessFailed(otherPart, 2L))
    }

    @Test
    fun anAppUpdateRetriesEveryFailureOnce() {
        val state = empty.copy(failed = setOf(3L), failedParts = mapOf(5L to SongPart.LANGUAGE.mask), failuresBuild = 100L)
        assertEquals(state, AnalysisJobPlan.forgetFailuresOfOtherBuilds(state, 100L))

        val updated = AnalysisJobPlan.forgetFailuresOfOtherBuilds(state, 200L)
        assertEquals(emptySet<Long>(), updated.failed)
        assertEquals(emptyMap<Long, Int>(), updated.failedParts)
        assertEquals(200L, updated.failuresBuild)
        val retried = AnalysisJobPlan.addFillIn(
            AnalysisJobPlan.add(updated, listOf(3L), emptySet(), true),
            listOf(5L), emptyList(), emptyList(), emptySet(), true,
        )
        assertEquals(listOf(3L, 5L), retried.pending)

        // It fails again: held back until the next update.
        val failedAgain = AnalysisJobPlan.finished(AnalysisJobPlan.finished(retried, 3L, true), 5L, true)
        assertEquals(setOf(3L), failedAgain.failed)
        assertEquals(emptyList<Long>(), AnalysisJobPlan.add(failedAgain, listOf(3L), emptySet(), true).pending)
        assertEquals(
            emptyList<Long>(),
            AnalysisJobPlan.addFillIn(failedAgain, listOf(5L), emptyList(), emptyList(), emptySet(), true).pending,
        )
    }

    @Test
    fun aSongTheAppCrashedOnTwiceHasFailedUntilTheNextUpdate() {
        val waiting = empty.copy(pending = listOf(1L, 2L), totalCount = 2, failuresBuild = 100L)
        val once = AnalysisJobPlan.diedOn(waiting, 1L, ProcessEnd.CRASH)
        assertEquals(listOf(1L, 2L), once.pending)
        // Stopping the job and queueing the song again does not start the count again.
        val again = AnalysisJobPlan.add(AnalysisJobPlan.cancel(once), listOf(1L, 2L), emptySet(), true)

        val twice = AnalysisJobPlan.diedOn(again, 1L, ProcessEnd.CRASH)
        assertEquals(listOf(2L), twice.pending)
        assertEquals(setOf(1L), twice.failed)
        assertEquals(emptyMap<Long, Int>(), twice.deaths)
        assertEquals(emptySet<Long>(), AnalysisJobPlan.forgetFailuresOfOtherBuilds(twice, 200L).failed)
    }

    @Test
    fun aFillInTheAppCrashedOnTwiceIsHeldBack() {
        val waiting = AnalysisJobPlan.addFillIn(empty, listOf(5L), emptyList(), emptyList(), emptySet(), true)
        val twice = (1..2).fold(waiting) { state, _ -> AnalysisJobPlan.diedOn(state, 5L, ProcessEnd.CRASH) }
        assertEquals(emptyList<Long>(), twice.pending)
        assertEquals(mapOf(5L to SongPart.LANGUAGE.mask), twice.failedParts)
    }

    @Test
    fun aSongWithoutALengthTheAppCrashedOnTwiceIsNotTriedAtTheNextStart() {
        fun queued(state: AnalysisJobState) = AnalysisJobPlan.addFillIn(
            state, emptyList(), emptyList(), emptyList(), emptySet(), true, lengthIds = listOf(5L),
        )
        // It failed once, and its next try ends the app.
        val failed = AnalysisJobPlan.finished(queued(empty), 5L, hasFailed = true, isRetriedAtStart = true)
        assertEquals(emptyList<Long>(), queued(failed).pending)
        val retried = queued(AnalysisJobPlan.allowRetriesAtStart(failed))
        assertEquals(listOf(5L), retried.pending)
        val twice = (1..2).fold(retried) { state, _ -> AnalysisJobPlan.diedOn(state, 5L, ProcessEnd.CRASH) }
        assertEquals(emptyList<Long>(), queued(AnalysisJobPlan.allowRetriesAtStart(twice)).pending)
    }

    @Test
    fun endsByAndroidNeverCountAndUnknownEndsOnlyAfterMany() {
        val waiting = empty.copy(pending = listOf(1L))
        assertEquals(waiting, (1..20).fold(waiting) { state, _ -> AnalysisJobPlan.diedOn(state, 1L, ProcessEnd.OTHER) })

        val four = (1..4).fold(waiting) { state, _ -> AnalysisJobPlan.diedOn(state, 1L, ProcessEnd.UNKNOWN) }
        assertEquals(listOf(1L), four.pending)
        assertEquals(emptyMap<Long, Int>(), AnalysisJobPlan.finished(four, 1L, hasFailed = false).deaths)
        assertEquals(setOf(1L), AnalysisJobPlan.diedOn(four, 1L, ProcessEnd.UNKNOWN).failed)
    }

    @Test
    fun songsThatGotTheirTagsAnotherWayLeaveTheQueueAndTheCounts() {
        val queued = AnalysisJobPlan.add(empty, listOf(1L, 2L, 3L, 4L), emptySet(), onlyWhileCharging = true)
        val withFillIns = AnalysisJobPlan.addFillIn(queued, emptyList(), listOf(5L, 6L), emptyList(), emptySet(), true)
        val paused = AnalysisJobPlan.finished(withFillIns, 1L, hasFailed = false).copy(isPaused = true)

        val left = AnalysisJobPlan.remove(paused, listOf(1L, 3L, 4L, 5L, 99L))

        assertEquals(listOf(2L, 6L), left.pending)
        assertEquals(setOf(6L), left.fillIn.keys)
        assertEquals(1, left.doneCount)
        assertEquals(2, left.totalCount)
        assertEquals(1, left.fillInTotalCount)
        assertEquals(true, left.isPaused)
    }

    @Test
    fun aChangedFileForgetsItsFailuresAndLeavesTheQueueOnlyWithAnotherSound() {
        val state = AnalysisJobState(
            pending = listOf(1L, 2L, 3L),
            fillIn = mapOf(2L to SongPart.LOUDNESS.mask),
            failed = setOf(4L, 5L),
            failedParts = mapOf(2L to SongPart.LANGUAGE.mask, 6L to SongPart.LANGUAGE.mask),
            retryAtStart = setOf(4L, 5L),
            deaths = mapOf(1L to 1, 3L to 1),
            totalCount = 2,
            fillInTotalCount = 1,
        )
        val changed = listOf(1L, 2L, 4L)
        val sameSound = AnalysisJobPlan.songFilesChanged(state, changed, isSoundSame = true)
        assertEquals(
            state.copy(
                failed = setOf(5L),
                failedParts = mapOf(6L to SongPart.LANGUAGE.mask),
                retryAtStart = setOf(5L),
                deaths = mapOf(3L to 1),
            ),
            sameSound,
        )
        assertEquals(
            sameSound.copy(pending = listOf(3L), fillIn = emptyMap(), totalCount = 1, fillInTotalCount = 0),
            AnalysisJobPlan.songFilesChanged(state, changed, isSoundSame = false),
        )
    }
}
