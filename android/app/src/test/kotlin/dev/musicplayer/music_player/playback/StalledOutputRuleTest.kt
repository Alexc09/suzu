package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Test

class StalledOutputRuleTest {
    private val rule = StalledOutputRule()

    private fun reopensAt(vararg positionsMs: Long) = positionsMs.map { rule.shouldReopen(0, it) }

    @Test
    fun movingMusicIsLeftAlone() {
        assertEquals(List(5) { false }, reopensAt(0, 1_000, 2_000, 2_250, 1_000))
    }

    @Test
    fun aPositionThatStandsStillOpensTheOutputAgainAfterThreeChecks() {
        assertEquals(listOf(false, false, false, true), reopensAt(5_000, 5_010, 4_990, 5_000))
    }

    @Test
    fun itTriesTwiceThenLeavesItToMedia3UntilTheMusicMoves() {
        val standstill = LongArray(4) { 5_000 }
        for (isReopened in listOf(true, true, false)) {
            rule.onPlayingStarted()
            assertEquals(listOf(false, false, false, isReopened), reopensAt(*standstill))
        }
        reopensAt(6_000, 7_000)
        assertEquals(listOf(false, false, false, true), reopensAt(8_000, 8_000, 8_000, 8_000))
    }

    @Test
    fun theNextSongCountsAsMoving() {
        assertEquals(listOf(false, false, false), reopensAt(0, 0, 0))
        assertEquals(false, rule.shouldReopen(1, 0))
    }
}
