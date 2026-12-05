package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Test

class PlayStatsTrackerTest {
    private var nowMs = 0L
    private var wallMs = WALL_START_MS
    private val finished = mutableListOf<FinishedSong>()
    private val completed get() = finished.filter { it.isCompleted }.map { it.songId to it.playedMs }
    private val skipped get() = finished.filterNot { it.isCompleted }.map { it.songId to it.playedMs }
    private val tracker = PlayStatsTracker(
        nowMs = { nowMs },
        wallClockMs = { wallMs },
        onFinished = { finished += it },
    )

    /** Moves both clocks, as real time passing does. */
    private fun advanceTo(ms: Long) {
        wallMs += ms - nowMs
        nowMs = ms
    }

    @Test
    fun autoAdvanceReportsCompletedWithTimePlayed() {
        tracker.start(songId = 1, isPlaying = true)
        advanceTo(180_000)
        tracker.onSongChanged(2, SongChangeReason.AUTO_ADVANCE)
        assertEquals(listOf(1L to 180_000L), completed)
        assertEquals(emptyList<Pair<Long, Long>>(), skipped)
    }

    @Test
    fun pausedTimeIsNotCounted() {
        tracker.start(songId = 1, isPlaying = true)
        advanceTo(10_000)
        tracker.onPlayingChanged(false)
        advanceTo(60_000)
        tracker.onPlayingChanged(true)
        advanceTo(65_000)
        tracker.onSongChanged(2, SongChangeReason.USER_SKIP)
        assertEquals(listOf(1L to 15_000L), skipped)
    }

    @Test
    fun nextSongStartsCountingFromZero() {
        tracker.start(songId = 1, isPlaying = true)
        advanceTo(5_000)
        tracker.onSongChanged(2, SongChangeReason.USER_SKIP)
        advanceTo(7_000)
        tracker.onSongChanged(3, SongChangeReason.USER_SKIP)
        assertEquals(listOf(1L to 5_000L, 2L to 2_000L), skipped)
    }

    @Test
    fun repeatOneReportsCompleted() {
        tracker.start(songId = 4, isPlaying = true)
        advanceTo(3_000)
        tracker.onSongChanged(4, SongChangeReason.REPEAT)
        assertEquals(listOf(4L to 3_000L), completed)
    }

    @Test
    fun queueChangeBeforeAnyPlayIsNotASkip() {
        tracker.start(songId = 1, isPlaying = false)
        tracker.onSongChanged(9, SongChangeReason.QUEUE_CHANGED)
        assertEquals(emptyList<Pair<Long, Long>>(), skipped)
    }

    @Test
    fun queueChangeAfterPlayingIsASkip() {
        tracker.start(songId = 1, isPlaying = true)
        advanceTo(1_000)
        tracker.onSongChanged(9, SongChangeReason.QUEUE_CHANGED)
        assertEquals(listOf(1L to 1_000L), skipped)
    }

    @Test
    fun endOfQueueReportsLastSongCompleted() {
        tracker.start(songId = 7, isPlaying = true)
        advanceTo(200_000)
        tracker.onPlayingChanged(false)
        tracker.onQueueEnded()
        assertEquals(listOf(7L to 200_000L), completed)
    }

    @Test
    fun firstSongOfAnEmptyPlayerReportsNothing() {
        tracker.start(songId = null, isPlaying = false)
        tracker.onSongChanged(1, SongChangeReason.QUEUE_CHANGED)
        assertEquals(0, completed.size + skipped.size)
    }

    @Test
    fun startTimeIsWhenTheSongFirstPlayedNotWhenItWasReported() {
        tracker.start(songId = 1, isPlaying = false)
        advanceTo(60_000)
        tracker.onPlayingChanged(true)
        advanceTo(70_000)
        tracker.onPlayingChanged(false)
        advanceTo(500_000)
        tracker.onSongChanged(2, SongChangeReason.USER_SKIP)
        assertEquals(FinishedSong(1, WALL_START_MS + 60_000, 10_000, isCompleted = false), finished.single())
    }

    @Test
    fun theNextSongStartsWhenTheFirstOneEndsWhilePlaying() {
        tracker.start(songId = 1, isPlaying = true)
        advanceTo(180_000)
        tracker.onSongChanged(2, SongChangeReason.AUTO_ADVANCE)
        advanceTo(200_000)
        tracker.onSongChanged(3, SongChangeReason.USER_SKIP)
        assertEquals(listOf(WALL_START_MS, WALL_START_MS + 180_000), finished.map { it.startedAtMs })
    }

    @Test
    fun finishReportsTheCurrentSongAsSkippedOnlyIfItPlayed() {
        tracker.start(songId = 5, isPlaying = true)
        advanceTo(42_000)
        tracker.finish()
        tracker.finish()
        assertEquals(listOf(5L to 42_000L), skipped)
    }

    private companion object {
        const val WALL_START_MS = 1_765_000_000_000L
    }
}
