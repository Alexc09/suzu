package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FadeRulesTest {
    private val song = 200_000L

    private fun volume(positionMs: Long, fadeMs: Long = 2_000, hasNext: Boolean = true, auto: Boolean = true) =
        SongFadeRule.volume(positionMs, song, fadeMs, hasNext, auto)

    @Test
    fun offKeepsFullVolume() {
        assertEquals(1f, volume(song - 100, fadeMs = 0), 0f)
        assertEquals(1f, volume(0, fadeMs = 0), 0f)
    }

    @Test
    fun shortFadeOutTakesTheLastSecond() {
        assertEquals(1f, volume(song - 1_500), 0f)
        assertEquals(1f, volume(song - 1_000), 0f)
        assertEquals(0.5f, volume(song - 500), 0.001f)
        assertEquals(0f, volume(song), 0f)
    }

    @Test
    fun longFadeInTakesTheFirstThreeSeconds() {
        assertEquals(0f, volume(0, fadeMs = 6_000), 0f)
        assertEquals(0.5f, volume(1_500, fadeMs = 6_000), 0.001f)
        assertEquals(1f, volume(3_000, fadeMs = 6_000), 0f)
    }

    @Test
    fun lastSongOfTheQueueDoesNotFadeOut() {
        assertEquals(1f, volume(song - 200, hasNext = false), 0f)
    }

    @Test
    fun aSkippedToSongStartsAtFullVolume() {
        assertEquals(1f, volume(100, auto = false), 0f)
    }

    @Test
    fun unknownLengthDoesNotFadeOut() {
        assertEquals(1f, SongFadeRule.volume(10_000, null, 2_000, true, false), 0f)
    }

    @Test
    fun nearFadeStartsAWholeFadeLengthBeforeTheEnd() {
        assertTrue(SongFadeRule.isNearFade(song - 2_000, song, 2_000, false))
        assertFalse(SongFadeRule.isNearFade(song - 2_001, song, 2_000, false))
        assertTrue(SongFadeRule.isNearFade(500, song, 2_000, true))
        assertFalse(SongFadeRule.isNearFade(500, song, 0, true))
    }

    @Test
    fun pauseRampGoesStraightToItsEnd() {
        assertEquals(1f, PauseFadeRule.volume(0, 300, 1f, 0f), 0f)
        assertEquals(0.5f, PauseFadeRule.volume(150, 300, 1f, 0f), 0.001f)
        assertEquals(0f, PauseFadeRule.volume(300, 300, 1f, 0f), 0f)
        assertEquals(0f, PauseFadeRule.volume(10, 0, 1f, 0f), 0f)
    }

    @Test
    fun aHalfDoneFadeTurnsBackAtTheSameSpeed() {
        assertEquals(150L, PauseFadeRule.durationFor(0.5f, 1f, 300))
        assertEquals(300L, PauseFadeRule.durationFor(1f, 0f, 300))
    }
}
