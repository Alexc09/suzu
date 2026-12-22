package dev.musicplayer.music_player.playback

/**
 * One try in each play of a song. It comes back once the song has played well for [GOOD_PLAYING_MS]
 * since the last one, so two faults far apart in a long file each get theirs, while a damaged place,
 * which fails again after a moment, does not. Counts only time that plays, by [nowMs]: a pause or a
 * jump to another place in the song mends nothing.
 */
class TryAfterGoodPlaying(private val nowMs: () -> Long) {
    private var isTaken = false
    private var playedMs = 0L
    private var playingSinceMs: Long? = null

    /** True when there is a try; it is used up now, and the minute starts again either way. */
    fun take(): Boolean {
        val isThere = !isTaken || playedMs + currentStretchMs() >= GOOD_PLAYING_MS
        isTaken = true
        playedMs = 0
        if (playingSinceMs != null) playingSinceMs = nowMs()
        return isThere
    }

    /** Another play of a song began. */
    fun giveBack() {
        isTaken = false
    }

    fun onIsPlayingChanged(isPlaying: Boolean) {
        playedMs += currentStretchMs()
        playingSinceMs = if (isPlaying) nowMs() else null
    }

    private fun currentStretchMs(): Long = playingSinceMs?.let { nowMs() - it } ?: 0

    private companion object {
        const val GOOD_PLAYING_MS = 60_000L
    }
}
