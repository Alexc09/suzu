package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Test

class PlayStatsTrackerTest {
    private var nowMs = 0L
    private val completed = mutableListOf<Pair<Long, Long>>()
    private val skipped = mutableListOf<Pair<Long, Long>>()
    private val tracker = PlayStatsTracker(
        nowMs = { nowMs },
        onCompleted = { id, ms -> completed += id to ms },
        onSkipped = { id, ms -> skipped += id to ms },
    )

    @Test
    fun autoAdvanceReportsCompletedWithTimePlayed() {
        tracker.start(songId = 1, isPlaying = true)
        nowMs = 180_000
        tracker.onSongChanged(2, SongChangeReason.AUTO_ADVANCE)
        assertEquals(listOf(1L to 180_000L), completed)
        assertEquals(emptyList<Pair<Long, Long>>(), skipped)
    }

    @Test
    fun pausedTimeIsNotCounted() {
        tracker.start(songId = 1, isPlaying = true)
        nowMs = 10_000
        tracker.onPlayingChanged(false)
        nowMs = 60_000
        tracker.onPlayingChanged(true)
        nowMs = 65_000
        tracker.onSongChanged(2, SongChangeReason.USER_SKIP)
        assertEquals(listOf(1L to 15_000L), skipped)
    }

    @Test
    fun nextSongStartsCountingFromZero() {
        tracker.start(songId = 1, isPlaying = true)
        nowMs = 5_000
        tracker.onSongChanged(2, SongChangeReason.USER_SKIP)
        nowMs = 7_000
        tracker.onSongChanged(3, SongChangeReason.USER_SKIP)
        assertEquals(listOf(1L to 5_000L, 2L to 2_000L), skipped)
    }

    @Test
    fun repeatOneReportsCompleted() {
        tracker.start(songId = 4, isPlaying = true)
        nowMs = 3_000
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
        nowMs = 1_000
        tracker.onSongChanged(9, SongChangeReason.QUEUE_CHANGED)
        assertEquals(listOf(1L to 1_000L), skipped)
    }

    @Test
    fun endOfQueueReportsLastSongCompleted() {
        tracker.start(songId = 7, isPlaying = true)
        nowMs = 200_000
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
}
