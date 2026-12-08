package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.SongPart
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WaitingMusicTest {
    private var lengths: Map<Long, Long>? = mapOf(1L to 100L, 2L to 200L, 3L to 600L)
    private var reads = 0
    private val music = WaitingMusic {
        reads++
        lengths
    }

    private fun waiting(vararg ids: Long) = AnalysisJobState(pending = ids.toList())

    @Test
    fun `adds up the songs waiting for a full analysis, not the fill-ins`() {
        val state = waiting(1, 2, 3).copy(fillIn = mapOf(2L to SongPart.TEMPO_KEY.mask))
        assertEquals(700L, music.leftMs(state))
    }

    @Test
    fun `a long queue is read once, and again only when new songs wait`() {
        lengths = (1L..5000L).associateWith { 10L }
        var state = AnalysisJobPlan.add(AnalysisJobState(), (1L..5000L).toList(), emptySet(), true)
        assertEquals(50_000L, music.leftMs(state))
        state = AnalysisJobPlan.finished(state, 1L, hasFailed = false)
        state = AnalysisJobPlan.remove(state, listOf(2L, 3L))
        assertEquals(49_970L, music.leftMs(state))
        assertEquals(1, reads)

        lengths = lengths!! + (5001L to 30L)
        state = AnalysisJobPlan.add(state, listOf(5001L), emptySet(), true)
        assertEquals(50_000L, music.leftMs(state))
        assertEquals(2, reads)
    }

    @Test
    fun `a song without a length counts as the average song`() {
        lengths = mapOf(1L to 100L, 2L to 200L, 3L to 600L, 4L to 0L)
        assertEquals(400L, music.leftMs(waiting(1, 4)))
        assertEquals(300L, music.leftMs(waiting(4)))
    }

    @Test
    fun `a song no longer on the phone counts nothing and is not looked up again`() {
        assertEquals(100L, music.leftMs(waiting(1, 99)))
        assertEquals(100L, music.leftMs(waiting(1, 99)))
        assertEquals(1, reads)
    }

    @Test
    fun `not known when no song has a length or the lengths can't be read, then tried again`() {
        lengths = null
        assertNull(music.leftMs(waiting(1)))
        lengths = mapOf(1L to 0L)
        assertNull(music.leftMs(waiting(1)))
        assertEquals(2, reads)
    }
}
