package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.analysis.job.StringsXml.textOf
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AnalysisNotificationTest {
    private fun add(state: AnalysisJobState, vararg ids: Long) =
        AnalysisJobPlan.add(state, ids.toList(), emptySet(), onlyWhileCharging = true)

    private fun addTempoKey(state: AnalysisJobState, vararg ids: Long) =
        AnalysisJobPlan.addFillIn(state, emptyList(), ids.toList(), emptyList(), emptySet(), onlyWhileCharging = true)

    @Test
    fun `a full analysis shows this run's counts`() {
        val twoDone = listOf(1L, 2L).fold(add(AnalysisJobState(), 1, 2, 3, 4, 5)) { state, id ->
            AnalysisJobPlan.finished(state, id, hasFailed = id == 2L)
        }
        assertEquals(AnalysisNotification.Progress(done = 2, total = 5, isFillIn = false), AnalysisNotification.progressOf(twoDone))
    }

    @Test
    fun `after a rescan the count is the new songs, not the library`() {
        // 72 songs analysed earlier; a rescan found 5 new songs, the first is done: "1 of 5", not "73 of 77".
        val library = AnalysisJobState(librarySongCount = 77)
        val oneDone = AnalysisJobPlan.finished(add(library, 101, 102, 103, 104, 105), 101L, hasFailed = false)
        assertEquals(AnalysisNotification.Progress(done = 1, total = 5, isFillIn = false), AnalysisNotification.progressOf(oneDone))
    }

    @Test
    fun `fill-ins keep their own run's counts even with the library count`() {
        val state = addTempoKey(AnalysisJobState(librarySongCount = 75), 7, 8, 9)
        assertEquals(AnalysisNotification.Progress(0, 3, isFillIn = true), AnalysisNotification.progressOf(state))
    }

    @Test
    fun `a song that only needs its length is updated, not analysed`() {
        val state = AnalysisJobPlan.addFillIn(
            AnalysisJobState(), emptyList(), emptyList(), emptyList(), emptySet(), onlyWhileCharging = true, lengthIds = listOf(7L, 8L),
        )
        assertEquals(AnalysisNotification.Progress(0, 2, isFillIn = true), AnalysisNotification.progressOf(state))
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

    /** 1 ms of work per ms of music in the background, so the music left is the time left. */
    private val background = AnalysisSpeeds(background = AnalysisSpeed(workMs = 1000, musicMs = 1000, songCount = 3))

    /** The whole library in one run: 646 songs, 434 still waiting. */
    private fun partway(speeds: AnalysisSpeeds) =
        add(AnalysisJobState(speeds = speeds), *LongArray(434) { it + 1L }).copy(doneCount = 212, totalCount = 646)

    @Test
    fun `the title has the time left, the percent and the count, the text the words`() {
        // The same rounded times as Dart's analysis_time_left_test.dart.
        val times = mapOf(
            0 to "Under 1 min left",
            1 to "1 min left",
            4 to "4 min left",
            45 to "45 min left",
            60 to "1 h left",
            75 to "1 h 15 min left",
            165 to "2 h 45 min left",
            540 to "9 h left",
        )
        for ((minutes, time) in times) {
            val content = AnalysisNotification.contentOf(partway(background)) { minutes * 60_000L }
            assertEquals("$time · 32% · 212 of 646 songs", textOf(content.title))
            assertEquals("Analysing songs. It goes faster while the app is open.", textOf(content.text))
            assertEquals(listOf(212, 646), listOf(content.barDone, content.barMax))
        }
    }

    @Test
    fun `the percent is rounded down, so it never says 100 before the last song`() {
        val almost = AnalysisJobState(speeds = background, doneCount = 199, totalCount = 200, pending = listOf(1L))
        assertEquals("Under 1 min left · 99% · 199 of 200 songs", textOf(AnalysisNotification.contentOf(almost) { 1_000L }.title))
    }

    /** Known with the app open, not in the background. */
    private val onlyAppOpen = AnalysisSpeeds(appOpen = AnalysisSpeed(workMs = 1000, musicMs = 1000, songCount = 50))

    @Test
    fun `until the time is known, the title has the percent and the count, and the bar the songs done`() {
        val content = AnalysisNotification.contentOf(add(AnalysisJobState(speeds = onlyAppOpen), 1, 2, 3, 4, 5)) { 60_000L }
        assertEquals("0% · 0 of 5 songs", textOf(content.title))
        assertEquals("Analysing songs. Working out the time left.", textOf(content.text))
        assertEquals(listOf(0, 5), listOf(content.barDone, content.barMax))

        val later = AnalysisNotification.contentOf(partway(onlyAppOpen)) { 60_000L }
        assertEquals("32% · 212 of 646 songs", textOf(later.title))
        assertEquals("Analysing songs. Working out the time left.", textOf(later.text))
    }

    @Test
    fun `one song has no plural`() {
        assertEquals("0% · 0 of 1 song", textOf(AnalysisNotification.contentOf(add(AnalysisJobState(), 1)) { null }.title))
    }

    @Test
    fun `fill-ins stay without a time, and so does a paused job`() {
        val fillIns = addTempoKey(AnalysisJobState(speeds = background), 7, 8, 9)
        val content = AnalysisNotification.contentOf(fillIns) { 60_000L }
        assertEquals("0% · 0 of 3 songs", textOf(content.title))
        assertEquals("Updating songs.", textOf(content.text))
        assertEquals(listOf(0, 3), listOf(content.barDone, content.barMax))

        val paused = AnalysisNotification.contentOf(partway(background).copy(isPaused = true)) { 60_000L }
        assertEquals("Analysing songs", textOf(paused.title))
        assertNull(paused.text)
    }
}
