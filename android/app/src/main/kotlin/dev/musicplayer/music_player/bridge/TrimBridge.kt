package dev.musicplayer.music_player.bridge

import android.content.ContentResolver
import android.graphics.Rect
import android.media.MediaExtractor
import android.os.Build
import android.os.SystemClock
import android.provider.MediaStore
import android.system.Os
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.songwrite.SongFileType
import dev.musicplayer.music_player.system.PickerBusyException
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import dev.musicplayer.music_player.tageditor.TagFileRules
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import dev.musicplayer.music_player.trim.CheckingSongCutter
import dev.musicplayer.music_player.trim.DecoderTrimAudio
import dev.musicplayer.music_player.trim.Mp4AudioCutter
import dev.musicplayer.music_player.trim.SafeTrim
import dev.musicplayer.music_player.trim.SongFileStamp
import dev.musicplayer.music_player.trim.TrimFileTypes
import dev.musicplayer.music_player.trim.TrimPreview
import dev.musicplayer.music_player.trim.TrimRange
import dev.musicplayer.music_player.trim.WaveformCache
import android.util.Log
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.FileInputStream

/** Flutter's trim page: file facts, the waveform, the preview player and the safe cut. Main thread. */
class TrimBridge(
    private val resolver: ContentResolver,
    private val audio: DecoderTrimAudio,
    private val safeTrim: SafeTrim,
    private val access: TagWriteAccess,
    private val rescan: MediaRescan,
    private val events: TrimEvents,
    private val setGestureExclusion: (Rect) -> Unit,
    previewOf: (TrimPreview.Listener) -> TrimPreview,
) : TrimHostApi {
    private val scope: CoroutineScope = MainScope()
    private val waveforms = WaveformCache(CACHED_SONGS)
    private val preview = previewOf(object : TrimPreview.Listener {
        override fun onPlaying(isPlaying: Boolean, positionMs: Long) = tell { events.onPreviewPlaying(isPlaying, positionMs) }

        override fun onEnded() = tell { events.onPreviewEnded() }
    })

    private fun tell(send: suspend () -> Unit) {
        scope.launch {
            try {
                send()
            } catch (e: BridgeError) {
                // No Dart listener: the trim page closed, and it stops the preview when it does.
                Log.w(TAG, "Preview event not delivered: ${e.message}")
            }
        }
    }

    private val canChangeFiles get() = Build.VERSION.SDK_INT >= TagFileRules.FIRST_WRITABLE_SDK

    private data class FileFacts(val displayName: String, val durationMs: Long, val sizeBytes: Long, val dateModifiedSec: Long, val path: String?)

    override suspend fun readTrimInfo(mediaStoreId: Long): TrimSongInfo = withContext(Dispatchers.IO) {
        val facts = facts(mediaStoreId) ?: throw BridgeError(FILE_NOT_FOUND_CODE, "no song $mediaStoreId", null)
        val extension = TrimFileTypes.extensionOf(facts.displayName)
        // Cut by what the file holds: an M4A named `.mp3` is cut as an M4A and keeps its name.
        val real = realExtension(mediaStoreId, extension)
        TrimSongInfo(
            extension,
            TrimFileTypes.isSupported(real, { isAacOnly(mediaStoreId) }, { isCuttable(mediaStoreId, it) }),
            facts.durationMs,
            canChangeFiles = canChangeFiles,
            androidVersion = Build.VERSION.RELEASE,
        )
    }

    override suspend fun loadWaveform(mediaStoreId: Long, decoding: TrimDecoding): TrimWaveformData =
        withContext(Dispatchers.IO) { waveformOf(mediaStoreId, decoding) }

    private fun waveformOf(mediaStoreId: Long, decoding: TrimDecoding): TrimWaveformData {
        audio.useDecoders(decoding.decodersPerCore.toInt(), decoding.maxDecoders.toInt())
        val stamp = stampOf(mediaStoreId)
        val waveform = stamp?.let(waveforms::get) ?: try {
            audio.waveform(MediaStoreSongFileStore.uriOf(mediaStoreId)).also { waveform ->
                // Kept only when the file did not change while it was read.
                if (stamp != null && stampOf(mediaStoreId) == stamp) waveforms.put(stamp, waveform)
            }
        } catch (e: AudioDecodeException) {
            throw BridgeError(DECODE_FAILED_CODE, e.message, null)
        }
        return TrimWaveformData(waveform.levels, waveform.blockMs, waveform.durationMs)
    }

    override suspend fun trimSong(
        mediaStoreId: Long,
        startMs: Long,
        endMs: Long,
        shownMs: Long,
        decoding: TrimDecoding,
    ): TrimResult {
        audio.useDecoders(decoding.decodersPerCore.toInt(), decoding.maxDecoders.toInt())
        preview.stop()
        val before = withContext(Dispatchers.IO) { facts(mediaStoreId) }
            ?: return TrimResult(TrimProblem.FILE_NOT_FOUND, 0, 0, 0)
        fun failed(problem: TrimProblem, rescuedPath: String? = null) =
            TrimResult(problem, before.durationMs, before.sizeBytes, before.dateModifiedSec, rescuedPath)
        if (!canChangeFiles) return failed(TrimProblem.ANDROID_TOO_OLD)
        val uri = MediaStoreSongFileStore.uriOf(mediaStoreId)
        val isGranted = try {
            access.request(listOf(uri))
        } catch (e: PickerBusyException) {
            throw BridgeError(SystemBridge.PICKER_BUSY_CODE, e.message, null)
        }
        if (!isGranted) return failed(TrimProblem.ACCESS_DENIED)
        // An end at (or past) the shown length means the end handle was not moved: keep it all.
        val range = TrimRange(startMs, endMs.takeIf { it < shownMs })
        // The song's decoded length from its waveform, while the file is still the one that was read.
        val songMs = {
            stampOf(mediaStoreId)?.let(waveforms::get)?.durationMs.also {
                Log.i(TAG, if (it == null) "Song length not known; decoding the song" else "Song length known: $it ms")
            }
        }
        val outcome = withContext(Dispatchers.IO) {
            val startedAt = SystemClock.elapsedRealtime()
            safeTrim.trim(mediaStoreId, range, shownMs, songMs).also {
                Log.i(TAG, "Trim of song $mediaStoreId took ${SystemClock.elapsedRealtime() - startedAt} ms")
            }
        }
        outcome.problem?.let {
            Log.w(TAG, "Trim of song $mediaStoreId failed: $it${outcome.reason?.let { reason -> " ($reason)" } ?: ""}")
            return failed(it, outcome.rescuedPath)
        }
        before.path?.let { rescan.rescan(it) }
        val after = withContext(Dispatchers.IO) {
            try {
                facts(mediaStoreId)
            } catch (e: RuntimeException) {
                // The song is cut: Flutter must hear that. The next scan reads its new facts.
                Log.w(TAG, "Couldn't look up a song after its trim", e)
                null
            }
        }?.takeUnless {
            // The media store has not read the cut file yet.
            it.sizeBytes == before.sizeBytes && it.dateModifiedSec == before.dateModifiedSec
        }
        return TrimResult(
            null,
            // Not the media store's: for an MP3 without a length header it only guesses.
            outcome.durationMs,
            after?.sizeBytes ?: 0,
            after?.dateModifiedSec ?: 0,
            androidDurationMs = after?.durationMs,
        )
    }

    override suspend fun startPreview(mediaStoreId: Long, fromMs: Long, toMs: Long) {
        preview.start(MediaStoreSongFileStore.uriOf(mediaStoreId), fromMs, toMs)
    }

    override suspend fun stopPreview() {
        preview.stop()
    }

    override fun setHandleArea(left: Long, top: Long, right: Long, bottom: Long) =
        setGestureExclusion(Rect(left.toInt(), top.toInt(), right.toInt(), bottom.toInt()))

    fun release() {
        preview.release()
        scope.cancel()
    }

    private fun facts(mediaStoreId: Long): FileFacts? {
        val columns = arrayOf(
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.Audio.AudioColumns.DURATION,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.DATE_MODIFIED,
            @Suppress("DEPRECATION") MediaStore.MediaColumns.DATA,
        )
        resolver.query(MediaStoreSongFileStore.uriOf(mediaStoreId), columns, null, null, null)?.use { cursor ->
            if (!cursor.moveToFirst()) return null
            return FileFacts(
                displayName = cursor.getString(0) ?: return null,
                durationMs = cursor.getLong(1),
                sizeBytes = cursor.getLong(2),
                dateModifiedSec = cursor.getLong(3),
                path = cursor.getString(4),
            )
        }
        return null
    }

    private fun stampOf(mediaStoreId: Long): SongFileStamp? = try {
        resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(mediaStoreId), "r")?.use {
            val stat = Os.fstat(it.fileDescriptor)
            val modifiedNs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                stat.st_mtim.tv_sec * NANOS_PER_SECOND + stat.st_mtim.tv_nsec
            } else {
                stat.st_mtime * NANOS_PER_SECOND
            }
            SongFileStamp(mediaStoreId, stat.st_size, modifiedNs)
        }
    } catch (e: Exception) {
        // Not readable now (gone, no access): nothing is taken from the cache.
        null
    }

    private fun realExtension(mediaStoreId: Long, named: String): String = try {
        resolver.openInputStream(MediaStoreSongFileStore.uriOf(mediaStoreId))?.use { SongFileType.extensionOf(named, it) } ?: named
    } catch (e: java.io.IOException) {
        named
    }

    private fun isAacOnly(mediaStoreId: Long): Boolean {
        val extractor = MediaExtractor()
        return try {
            resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(mediaStoreId), "r")?.use {
                extractor.setDataSource(it.fileDescriptor)
                Mp4AudioCutter.isAacOnly(extractor)
            } ?: false
        } catch (e: java.io.IOException) {
            false
        } finally {
            extractor.release()
        }
    }

    private fun isCuttable(mediaStoreId: Long, cutter: CheckingSongCutter): Boolean = try {
        resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(mediaStoreId), "r")?.use {
            cutter.canCut(FileInputStream(it.fileDescriptor).channel)
        } ?: false
    } catch (e: java.io.IOException) {
        false
    }

    private companion object {
        const val TAG = "TrimBridge"
        const val FILE_NOT_FOUND_CODE = "file-not-found"
        const val DECODE_FAILED_CODE = "decode-failed"
        const val NANOS_PER_SECOND = 1_000_000_000L

        /** Waveforms kept: a few songs' worth (about 25 KB for 10 minutes each). */
        const val CACHED_SONGS = 8
    }
}
