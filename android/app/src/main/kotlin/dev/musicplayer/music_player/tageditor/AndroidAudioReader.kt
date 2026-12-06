package dev.musicplayer.music_player.tageditor

import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.File
import java.io.IOException

/**
 * How Android's own media reader (the one the player and the media store use) sees a file: the
 * length of its first audio track, or null when it finds none. The tag check needs this as well
 * as TagLib's read-back, because a tag TagLib reads fine can still stop Android playing the file.
 */
fun interface AndroidAudioReader {
    fun audioTrackLengthMs(file: File): Long?
}

/** [AndroidAudioReader] on `MediaExtractor`. */
class MediaExtractorAudioReader : AndroidAudioReader {
    override fun audioTrackLengthMs(file: File): Long? {
        val extractor = MediaExtractor()
        return try {
            extractor.setDataSource(file.path)
            val audio = (0 until extractor.trackCount).map(extractor::getTrackFormat)
                .firstOrNull { it.getString(MediaFormat.KEY_MIME).orEmpty().startsWith("audio/") }
                ?: return null
            if (audio.containsKey(MediaFormat.KEY_DURATION)) audio.getLong(MediaFormat.KEY_DURATION) / MICROS_PER_MS else 0L
        } catch (e: IOException) {
            // Android could not open the file as media at all: no audio track.
            null
        } finally {
            extractor.release()
        }
    }

    private companion object {
        const val MICROS_PER_MS = 1000L
    }
}
