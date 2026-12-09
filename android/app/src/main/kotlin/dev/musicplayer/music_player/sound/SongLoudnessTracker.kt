package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Metadata
import androidx.media3.common.Timeline
import androidx.media3.common.audio.AudioProcessor.StreamMetadata
import androidx.media3.common.util.UnstableApi

/**
 * Finds out which song a new audio stream plays, how loud it is and its tempo, so levelling and the
 * delay effect change exactly where that song's sound starts.
 *
 * Media3 configures the audio sink for each stream with the stream's format (which carries the
 * file's tags) and its period id, and later flushes the audio steps with the same period id when
 * that stream's sound starts. [onStreamConfigured] keeps the ReplayGain tag of each period;
 * [songOf] turns the period into our song id (the media item's id) and its loudness.
 *
 * [loudnessOf] gets the song id and its tag gain (null when untagged) and applies the levelling
 * rule (tag → measured → assumed). [bpmOf] gets the song id.
 */
@OptIn(UnstableApi::class)
class SongLoudnessTracker(
    private val loudnessOf: (songId: Long, tagGainDb: Double?) -> SongLoudness,
    private val bpmOf: (songId: Long) -> Double?,
) {
    /** Tag gain by period id, for the few streams configured but not yet started. */
    private val tagGainByPeriod = object : LinkedHashMap<Any, Double?>() {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<Any, Double?>?) = size > REMEMBERED_STREAMS
    }

    @Synchronized
    fun onStreamConfigured(periodUid: Any?, metadata: Metadata?) {
        if (periodUid != null) tagGainByPeriod[periodUid] = ReplayGainTags.trackGainDb(metadata)
    }

    /** The song of the stream that starts now, or null when the stream does not say. */
    fun songOf(stream: StreamMetadata): StreamSong? {
        val periodUid = stream.periodUid ?: return null
        val songId = songIdOf(stream.timeline, periodUid) ?: return null
        val tagGainDb = synchronized(this) { tagGainByPeriod[periodUid] }
        return StreamSong(songId, loudnessOf(songId, tagGainDb), bpmOf(songId))
    }

    private fun songIdOf(timeline: Timeline, periodUid: Any): Long? {
        val periodIndex = timeline.getIndexOfPeriod(periodUid)
        if (periodIndex == C.INDEX_UNSET) return null
        val period = timeline.getPeriod(periodIndex, Timeline.Period())
        val window = timeline.getWindow(period.windowIndex, Timeline.Window())
        return window.mediaItem.mediaId.toLongOrNull()
    }

    private companion object {
        /** The next song is configured while the current one plays; a few is plenty. */
        const val REMEMBERED_STREAMS = 8
    }
}
