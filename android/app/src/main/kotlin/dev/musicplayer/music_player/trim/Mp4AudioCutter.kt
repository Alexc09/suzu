package dev.musicplayer.music_player.trim

import android.content.Context
import android.media.MediaExtractor
import android.media.MediaFormat
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.media3.common.MediaItem
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.InAppMp4Muxer
import androidx.media3.transformer.Transformer
import dev.musicplayer.music_player.tageditor.TagWriter
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Cuts an M4A/MP4 file holding one AAC audio track with Media3 Transformer. With one item, no
 * effects and an output format the MP4 muxer takes, Transformer copies the AAC frames as they are
 * (no re-encoding, `TransformerUtil.shouldTranscodeAudio`), so the cut lands on an AAC frame
 * (about 23 ms). Transformer writes no tags, so every tag and picture of the old file is copied
 * back with TagLib. Blocks the calling thread (never the main thread) until the export ends.
 */
class Mp4AudioCutter(private val context: Context, private val tags: TagWriter) : SongCutter {

    override fun cut(source: File, target: File, range: TrimRange): CutLength {
        val sourceMs = durationMsOf(source) ?: throw TrimCutException("No AAC track")
        val endMs = (range.endMs ?: sourceMs).coerceAtMost(sourceMs)
        if (endMs - range.startMs < TrimRange.MIN_KEPT_MS) throw TrimTooShortException()
        val oldTags = tags.read(source) ?: throw TrimCutException("Can't read the tags")
        val clipping = MediaItem.ClippingConfiguration.Builder().setStartPositionMs(range.startMs)
        if (range.endMs != null) clipping.setEndPositionMs(endMs)
        val item = MediaItem.Builder().setUri(android.net.Uri.fromFile(source)).setClippingConfiguration(clipping.build()).build()
        export(EditedMediaItem.Builder(item).setRemoveVideo(true).build(), target)
        // No pictures: pass null, as an empty list makes TagLib write an empty `covr` box, and
        // Android's MP4 reader then finds no audio track in the file (seen on Android 16).
        if (!tags.write(target, stillTrueAfterCut(oldTags.properties), oldTags.pictures.ifEmpty { null })) {
            Log.w(TAG, "Couldn't copy the tags back")
            throw TrimCutException("Can't copy the tags back")
        }
        return CutLength(endMs - range.startMs, PRECISION_MS)
    }

    private fun export(item: EditedMediaItem, target: File) {
        val done = CountDownLatch(1)
        var error: ExportException? = null
        var transformer: Transformer? = null
        val main = Handler(Looper.getMainLooper())
        main.post {
            transformer = Transformer.Builder(context)
                // By default the muxer keeps 400 KB free at the start for files that are streamed,
                // which can make a trimmed song bigger than it was.
                .setMuxerFactory(InAppMp4Muxer.Factory().setAttemptStreamableOutputEnabled(false))
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) = done.countDown()

                    override fun onError(composition: Composition, exportResult: ExportResult, exportException: ExportException) {
                        error = exportException
                        done.countDown()
                    }
                })
                .build()
                .also { it.start(item, target.path) }
        }
        if (!done.await(EXPORT_TIMEOUT_MINUTES, TimeUnit.MINUTES)) {
            main.post { transformer?.cancel() }
            throw TrimCutException("Transformer took too long")
        }
        error?.let {
            Log.w(TAG, "Transformer failed: ${it.errorCodeName}", it)
            throw TrimCutException("Transformer failed: ${it.errorCodeName}")
        }
    }

    companion object {
        private const val TAG = "Mp4AudioCutter"
        private const val AAC_MIME = "audio/mp4a-latm"
        private const val EXPORT_TIMEOUT_MINUTES = 10L

        /** One AAC frame at each end: the longest usual ones (HE-AAC, 2048 samples) last 46 ms. */
        private const val PRECISION_MS = 100L

        /**
         * The tags without iTunes' note of the silence to skip at both ends (`iTunSMPB`): it is
         * about the old ends, so players would skip sound of the new ones.
         */
        internal fun stillTrueAfterCut(properties: Map<String, List<String>>): Map<String, List<String>> =
            properties.filterKeys { !it.endsWith(GAPLESS_NOTE, ignoreCase = true) }

        private const val GAPLESS_NOTE = "iTunSMPB"

        /** Whether [extractor]'s file holds exactly one track, AAC audio. */
        fun isAacOnly(extractor: MediaExtractor): Boolean =
            extractor.trackCount == 1 && extractor.getTrackFormat(0).getString(MediaFormat.KEY_MIME) == AAC_MIME

        private fun durationMsOf(file: File): Long? {
            val extractor = MediaExtractor()
            return try {
                extractor.setDataSource(file.path)
                if (!isAacOnly(extractor)) return null
                val format = extractor.getTrackFormat(0)
                if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) / 1000 else null
            } catch (e: java.io.IOException) {
                null
            } finally {
                extractor.release()
            }
        }
    }
}
