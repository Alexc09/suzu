package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.SongPart
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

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

    /** The words as strings.xml has them, with the numbers filled in. */
    private fun textOf(words: AnalysisNotification.Words?): String? {
        if (words == null) return null
        val name = R.string::class.java.fields.first { it.getInt(null) == words.id }.name
        val strings = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/res/values/strings.xml")).getElementsByTagName("string")
        val text = (0 until strings.length).map { strings.item(it) as Element }.first { it.getAttribute("name") == name }.textContent
        return text.format(*words.numbers.toTypedArray())
    }

    /** 1 ms of work per ms of music in the background, so the music left is the time left. */
    private val background = AnalysisSpeeds(background = AnalysisSpeed(workMs = 1000, musicMs = 1000, songCount = 3))

    /** 646 songs in the library, 434 still waiting. */
    private fun partway(speeds: AnalysisSpeeds) =
        add(AnalysisJobState(librarySongCount = 646, speeds = speeds), *LongArray(434) { it + 1L })

    @Test
    fun `the title has the time left in the background`() {
        // The same examples as Dart's analysis_time_left_test.dart.
        val titles = mapOf(
            0 to "Less than a minute left to analyse songs",
            1 to "1 min left to analyse songs",
            4 to "4 min left to analyse songs",
            45 to "45 min left to analyse songs",
            60 to "1 h left to analyse songs",
            75 to "1 h 15 min left to analyse songs",
            165 to "2 h 45 min left to analyse songs",
            540 to "9 h left to analyse songs",
        )
        for ((minutes, title) in titles) {
            val content = AnalysisNotification.contentOf(partway(background)) { minutes * 60_000L }
            assertEquals(title, textOf(content.title))
            assertEquals("212 of 646 songs analysed. It goes faster while the app is open.", textOf(content.text))
            assertEquals(listOf(212, 646, false), listOf(content.barDone, content.barMax, content.isBarMoving))
        }
    }

    /** Known with the app open, not in the background. */
    private val onlyAppOpen = AnalysisSpeeds(appOpen = AnalysisSpeed(workMs = 1000, musicMs = 1000, songCount = 50))

    @Test
    fun `the first songs say that the time is being worked out, with a moving bar`() {
        val twoDone = add(AnalysisJobState(librarySongCount = 5, speeds = onlyAppOpen), 1, 2, 3)
        val content = AnalysisNotification.contentOf(twoDone) { 60_000L }
        assertEquals("Analysing songs", textOf(content.title))
        assertEquals("Working out the time left. It goes faster while the app is open.", textOf(content.text))
        assertEquals(true, content.isBarMoving)
    }

    @Test
    fun `later, without a background speed (the app stayed open), the songs done still show`() {
        val content = AnalysisNotification.contentOf(partway(onlyAppOpen)) { 60_000L }
        assertEquals("Analysing songs", textOf(content.title))
        assertEquals("212 of 646 songs analysed. It goes faster while the app is open.", textOf(content.text))
        assertEquals(listOf(212, 646, false), listOf(content.barDone, content.barMax, content.isBarMoving))
    }

    @Test
    fun `fill-ins stay without a time, and so does a paused job`() {
        val fillIns = addTempoKey(AnalysisJobState(speeds = background), 7, 8, 9)
        val content = AnalysisNotification.contentOf(fillIns) { 60_000L }
        assertEquals("Analysing songs", textOf(content.title))
        assertEquals("0 of 3 songs updated", textOf(content.text))
        assertEquals(listOf(0, 3, false), listOf(content.barDone, content.barMax, content.isBarMoving))

        val paused = AnalysisNotification.contentOf(partway(background).copy(isPaused = true)) { 60_000L }
        assertEquals("Analysing songs", textOf(paused.title))
        assertNull(paused.text)
    }
}
