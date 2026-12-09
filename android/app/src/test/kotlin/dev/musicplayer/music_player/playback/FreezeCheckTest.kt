package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class FreezeCheckTest {
    private var nowMs = 0L
    private val waitingPings = ArrayList<Runnable>()
    private val check = FreezeCheck({ nowMs }) { ping -> waitingPings.add(ping) }

    /** The playback thread handles its messages. */
    private fun runPings() {
        waitingPings.forEach(Runnable::run)
        waitingPings.clear()
    }

    private fun checkAt(atMs: Long): FreezeStep {
        nowMs = atMs
        return check.onCheck()
    }

    @Test
    fun `a thread that answers every ping is never frozen`() {
        for (atMs in 0L..60_000L step PlaybackWatchdog.CHECK_EVERY_MS) {
            assertEquals(FreezeStep.None, checkAt(atMs))
            runPings()
        }
    }

    @Test
    fun `a frozen thread is logged once, then unfrozen at each check, then reported thawed`() {
        checkAt(0)
        assertEquals(FreezeStep.None, checkAt(2_000))
        assertEquals(FreezeStep.Frozen(4_000), checkAt(4_000))
        assertEquals(FreezeStep.Unfreeze(6_000, isFirst = true), checkAt(6_000))
        assertEquals(FreezeStep.Unfreeze(8_000, isFirst = false), checkAt(8_000))
        runPings()
        assertEquals(FreezeStep.Thawed(10_000), checkAt(10_000))
        // Healthy again: a new freeze is logged afresh.
        runPings()
        checkAt(12_000)
        assertEquals(FreezeStep.None, checkAt(14_000))
        assertEquals(FreezeStep.Frozen(4_000), checkAt(16_000))
    }

    @Test
    fun `the stack is logged before the first unfreeze even when checks come late`() {
        checkAt(0)
        assertEquals(FreezeStep.Frozen(7_000), checkAt(7_000))
        assertEquals(FreezeStep.Unfreeze(7_500, isFirst = true), checkAt(7_500))
    }

    @Test
    fun `a short pause that was never logged is not reported as thawed`() {
        checkAt(0)
        assertEquals(FreezeStep.None, checkAt(2_000))
        runPings()
        assertEquals(FreezeStep.None, checkAt(4_000))
    }

    @Test
    fun `a looper that takes no ping is never called frozen`() {
        val closed = FreezeCheck({ nowMs }) { false }
        for (atMs in 0L..20_000L step PlaybackWatchdog.CHECK_EVERY_MS) {
            nowMs = atMs
            assertEquals(FreezeStep.None, closed.onCheck())
        }
    }

    @Test
    fun `thread CPU time is read from the stat line, also with spaces in the thread name`() {
        // Made-up line: utime 1234 and stime 56 ticks (fields 14 and 15).
        val line = "4321 (ExoPlayer:Playback x) R 1 2 3 4 5 6 7 8 9 10 1234 56 0 0 20 0 30 0"
        assertEquals((1234L + 56L) * 10, ThreadCpuTime.parseMs(line))
        assertNull(ThreadCpuTime.parseMs("4321 (short) R 1 2"))
    }
}
