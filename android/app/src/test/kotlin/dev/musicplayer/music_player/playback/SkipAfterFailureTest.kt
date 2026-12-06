package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SkipAfterFailureTest {
    @Test
    fun `a failed song moves on to the next one`() {
        assertEquals(3, SkipAfterFailure.nextIndex(2, songCount = 5, isRepeatAll = false, failuresInARow = 1))
    }

    @Test
    fun `the last song stops, unless repeat all goes back to the first`() {
        assertNull(SkipAfterFailure.nextIndex(4, songCount = 5, isRepeatAll = false, failuresInARow = 1))
        assertEquals(0, SkipAfterFailure.nextIndex(4, songCount = 5, isRepeatAll = true, failuresInARow = 1))
    }

    @Test
    fun `a queue where every song failed stops instead of looping`() {
        assertNull(SkipAfterFailure.nextIndex(1, songCount = 3, isRepeatAll = true, failuresInARow = 3))
        assertNull(SkipAfterFailure.nextIndex(0, songCount = 1, isRepeatAll = true, failuresInARow = 1))
    }
}
