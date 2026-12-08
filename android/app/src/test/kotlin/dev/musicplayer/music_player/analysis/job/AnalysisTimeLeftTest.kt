package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.SongPart
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AnalysisTimeLeftTest {
    private val minute = 60_000L
    private val hour = 60 * minute

    /** A 4-minute song that took [seconds] of work. */
    private fun song(seconds: Int, isAppOpen: Boolean) = MeasuredSong(seconds * 1000L, 4 * minute, isAppOpen)

    private fun learn(vararg songs: MeasuredSong) = songs.fold(AnalysisSpeeds()) { speeds, song -> speeds.with(song) }

    private fun running(speeds: AnalysisSpeeds) = AnalysisJobState(pending = listOf(1L), totalCount = 1, speeds = speeds)

    private fun inApp(speeds: AnalysisSpeeds, musicMs: Long?) =
        AnalysisTimeLeft.minutesInApp(running(speeds), JobActivity.RUNNING) { musicMs }

    private fun inBackground(speeds: AnalysisSpeeds, musicMs: Long?) =
        AnalysisTimeLeft.minutesInBackground(running(speeds)) { musicMs }

    @Test
    fun `rounds as the design says, also just below and at every border`() {
        val examples = listOf(
            0L to 0,
            minute - 1 to 0,
            minute to 1,
            4 * minute + 29_999 to 4,
            4 * minute + 30_000 to 5,
            9 * minute + 29_999 to 9,
            10 * minute - 1 to 10,
            10 * minute to 10,
            12 * minute + 30_000 - 1 to 10,
            12 * minute + 30_000 to 15,
            45 * minute to 45,
            hour - 1 to 60,
            hour to 60,
            hour + 7 * minute + 30_000 - 1 to 60,
            hour + 7 * minute + 30_000 to 75,
            3 * hour - 1 to 180,
            3 * hour to 180,
            3 * hour + 30 * minute - 1 to 180,
            3 * hour + 30 * minute to 240,
            9 * hour to 540,
            83 * hour to 83 * 60,
        )
        for ((ms, minutes) in examples) assertEquals("$ms ms", minutes, AnalysisTimeLeft.roundedMinutes(ms))
    }

    @Test
    fun `the rounded time never goes up while the time goes down`() {
        val rounded = (0L..5 * hour step 1000).map(AnalysisTimeLeft::roundedMinutes)
        assertEquals(rounded.sorted(), rounded)
    }

    @Test
    fun `a speed is known after 3 songs in that situation`() {
        val two = learn(song(8, true), song(8, true))
        assertNull(inApp(two, 100 * minute))
        // A song in the background does not make the app's speed known.
        assertNull(inApp(two.with(song(60, false)), 100 * minute))
        // 8 s for 4 minutes of music: 120 minutes of music take 4 minutes.
        assertEquals(4, inApp(two.with(song(8, true)), 120 * minute))
    }

    @Test
    fun `the app uses the speed on screen, the notification the one in the background`() {
        val speeds = learn(*Array(3) { song(8, true) }, *Array(3) { song(80, false) })
        assertEquals(4, inApp(speeds, 120 * minute))
        assertEquals(40, inBackground(speeds, 120 * minute))
        assertNull(inBackground(learn(*Array(9) { song(8, true) }), 120 * minute))
    }

    @Test
    fun `speed is work time per music time, so a long song counts for its length`() {
        val speeds = learn(song(8, true), song(8, true), MeasuredSong(240_000, 60 * minute, true))
        val expected = (8_000 + 8_000 + 240_000) / (68.0 * minute)
        assertEquals(expected, speeds.appOpen.workMs.toDouble() / speeds.appOpen.musicMs, expected * 0.05)
    }

    @Test
    fun `newer songs count more, so the speed follows the phone`() {
        val fast = Array(100) { song(8, true) }
        val slow = Array(100) { song(16, true) }
        assertTrue(inApp(learn(*fast, *slow), 1200 * minute)!! > inApp(learn(*slow, *fast), 1200 * minute)!!)
        // 16 s a song gives 80 minutes; after 100 slow songs the fast ones hardly count.
        assertEquals(75, inApp(learn(*fast, *slow), 1200 * minute))
    }

    @Test
    fun `a song during which the app came on or left the screen counts for neither speed`() {
        val screen = AppOnScreen()
        val hidden = screen.now()
        assertFalse(hidden.isOnScreen)
        screen.onActivityStarted()
        val shown = screen.now()
        assertTrue(shown.isOnScreen)
        assertNull(MeasuredSong.of(8_000, 4 * minute, hidden, shown))
        assertEquals(song(8, true), MeasuredSong.of(8_000, 4 * minute, shown, screen.now()))
        // Away and back again during one song.
        screen.onActivityStopped()
        screen.onActivityStarted()
        assertNull(MeasuredSong.of(8_000, 4 * minute, shown, screen.now()))
        assertEquals(song(8, false), MeasuredSong.of(8_000, 4 * minute, hidden, hidden))
    }

    @Test
    fun `a second activity that starts before the first stops keeps the app on screen`() {
        val screen = AppOnScreen().apply { onActivityStarted() }
        val before = screen.now()
        screen.onActivityStarted()
        screen.onActivityStopped()
        assertEquals(before, screen.now())
        screen.onActivityStopped()
        assertNotEquals(before, screen.now())
    }

    @Test
    fun `a song without work time or music teaches nothing`() {
        val moment = AppOnScreen().now()
        assertNull(MeasuredSong.of(0, 4 * minute, moment, moment))
        assertNull(MeasuredSong.of(8_000, 0, moment, moment))
    }

    @Test
    fun `no time in the app when paused, waiting, done or only fill-ins are left`() {
        val known = learn(song(8, true), song(8, true), song(8, true))
        for (activity in JobActivity.entries - JobActivity.RUNNING) {
            assertNull("$activity", AnalysisTimeLeft.minutesInApp(running(known), activity) { hour })
        }
        val fillIns = AnalysisJobState(pending = listOf(1L), fillIn = mapOf(1L to SongPart.LOUDNESS.mask), speeds = known)
        assertNull(AnalysisTimeLeft.minutesInApp(fillIns, JobActivity.RUNNING) { hour })
    }

    @Test
    fun `no time when the music left can't be told`() {
        assertNull(inApp(learn(song(8, true), song(8, true), song(8, true)), null))
    }

    @Test
    fun `cancelling the run keeps the speeds`() {
        val known = learn(song(8, true), song(80, false))
        assertEquals(known, AnalysisJobPlan.cancel(running(known)).speeds)
    }
}
