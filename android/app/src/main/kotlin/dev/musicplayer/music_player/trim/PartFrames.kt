package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.analysis.AudioDecodeException

/**
 * Counts the decoded frames of one part of a song that fall inside the part, so the counts of
 * parts decoded side by side add up to what one decode from start to end counts. A frame's place
 * comes from its chunk's time: frames before [fromFrame] (decoded only so the decoder settles
 * after a seek) belong to the part before, frames from [toFrame] on to the part after. Null
 * [fromFrame]: the song's first part, which also counts frames before time 0. Null [toFrame]: the
 * last part. After a seek a decoder's first chunks can hold fewer frames than their times say (an
 * Opus decoder drops its first 80 ms), so the decoder must begin [settleFrames] before [fromFrame].
 */
class PartFrames(private val fromFrame: Long?, private val toFrame: Long?, private val settleFrames: Long = 0) {
    var count = 0L
        private set
    private var earliest = Long.MAX_VALUE
    private var latest = Long.MIN_VALUE

    /** One decoded chunk of [frames] frames, of which the first is the song's frame [firstFrame]. */
    fun add(firstFrame: Long, frames: Int) {
        if (frames <= 0) return
        earliest = minOf(earliest, firstFrame)
        latest = maxOf(latest, firstFrame + frames)
        val start = if (fromFrame == null) firstFrame else maxOf(firstFrame, fromFrame)
        val end = if (toFrame == null) firstFrame + frames else minOf(firstFrame + frames, toFrame)
        if (end > start) count += end - start
    }

    /** Whether the decoder began early enough before the part's start (a seek can land late). */
    val coversItsStart get() = fromFrame == null || earliest <= fromFrame - settleFrames + SLACK_FRAMES

    /** Whether the decoder went on to the part's end. */
    private val reachesItsEnd get() = toFrame == null || latest >= toFrame - SLACK_FRAMES

    companion object {
        /** Rounding a chunk's time to a frame can put it a frame off. */
        private const val SLACK_FRAMES = 2

        /**
         * The frames of all [parts], in song order. Throws [AudioDecodeException] unless they join
         * with nothing left out between them: each part that has sound began at its start, and the
         * part before it went on to its end. Parts with no sound may only come last, and only when
         * the sound ended inside the last part with sound (the song is shorter than its file
         * said): when that part went on to its end, the next one's seek failed without a word.
         */
        fun total(parts: List<PartFrames>): Long {
            val heard = parts.indexOfLast { it.count > 0 }
            if (heard < 0) throw AudioDecodeException("The song has no sound")
            for (index in 0..heard) {
                val part = parts[index]
                if (!part.coversItsStart) throw AudioDecodeException("Part ${index + 1} began too late")
                if (index < heard && (part.count == 0L || !part.reachesItsEnd)) throw AudioDecodeException("Part ${index + 1} stopped before its end")
            }
            if (heard < parts.lastIndex && parts[heard].reachesItsEnd) {
                throw AudioDecodeException("Part ${heard + 2} has no sound, though the song goes on")
            }
            return parts.sumOf { it.count }
        }
    }
}
