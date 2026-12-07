package dev.musicplayer.music_player.bridge

import android.content.ContentResolver
import android.net.Uri
import android.os.Build
import android.util.Log
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import dev.musicplayer.music_player.zip.DownloadZipTarget
import dev.musicplayer.music_player.zip.PickedFolderZipTarget
import dev.musicplayer.music_player.zip.SongZipExport
import dev.musicplayer.music_player.zip.UnfinishedZip
import dev.musicplayer.music_player.zip.ZipFailedException
import dev.musicplayer.music_player.zip.ZipProblem
import dev.musicplayer.music_player.zip.ZipSource
import dev.musicplayer.music_player.zip.ZipTarget
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.async
import kotlinx.coroutines.cancel
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.FileNotFoundException
import java.io.IOException
import java.util.concurrent.atomic.AtomicReference

/** Export › "Playlist and its songs". Main thread; the songs are only read. */
class SongZipBridge(
    private val resolver: ContentResolver,
    private val export: SongZipExport,
    private val unfinished: UnfinishedZip,
    private val events: SongZipEvents,
) : SongZipHostApi {
    private val scope: CoroutineScope = MainScope()
    private var running: Job? = null

    override fun canSaveToDownload(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    override suspend fun songFileSizes(mediaStoreIds: List<Long>): List<Long?> =
        withContext(Dispatchers.IO) {
            mediaStoreIds.map {
                ensureActive()
                sizeOf(it)
            }
        }

    override suspend fun saveZip(request: SongZipRequest): String {
        if (running?.isActive == true) throw BridgeError(BUSY_CODE, "A zip is being saved", null)
        // In this bridge's own scope: closing the app cancels it, and the half file is deleted.
        val saved = AtomicReference<String>()
        val job = scope.async(Dispatchers.IO) {
            oneAtATime.withLock { saved.set(save(request, coroutineContext[Job]!!)) }
        }
        running = job
        try {
            job.await()
            return saved.get()
        } catch (e: CancellationException) {
            // Cancelled too late: the zip is whole and in its folder, so it counts as saved.
            saved.get()?.let { return it }
            if (scope.coroutineContext[Job]?.isActive == true) unfinished.forget()
            throw BridgeError(CANCELLED_CODE, "Cancelled", null)
        } catch (e: ZipFailedException) {
            Log.w(TAG, "Zip export failed: ${e.problem}")
            unfinished.forget()
            throw BridgeError(codeOf(e.problem), e.message, e.songName)
        }
    }

    override fun cancelZip() {
        running?.cancel()
    }

    override suspend fun takeInterruptedZip(): String? =
        // Waits for an export of a closed screen that is still deleting its half file.
        withContext(Dispatchers.IO) { oneAtATime.withLock { export.takeInterrupted() } }

    /** The app's screen is closing: stops the export. Its record stays, for the next start's message. */
    fun release() = scope.cancel()

    private fun save(request: SongZipRequest, job: Job): String {
        val total = request.songs.sumOf { sizeOf(it.mediaStoreId) ?: 0L }
        val step = maxOf(total / PROGRESS_STEPS, 1L)
        var told = 0L
        return export.save(
            target = targetOf(request.treeUri),
            zipName = request.zipName,
            playlistFileName = request.playlistFileName,
            playlistText = request.playlistText,
            songs = request.songs.map { song -> ZipSource(song.nameInZip) { open(song.mediaStoreId) } },
            expectedBytes = total,
            beforeFinish = { job.ensureActive() },
        ) { copied ->
            job.ensureActive()
            if (copied - told >= step) {
                told = copied
                tell(copied)
            }
        }
    }

    private fun targetOf(treeUri: String?): ZipTarget = when {
        treeUri != null -> PickedFolderZipTarget(resolver, Uri.parse(treeUri))
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q -> DownloadZipTarget(resolver)
        else -> throw ZipFailedException(ZipProblem.FOLDER_UNAVAILABLE, null, null)
    }

    private fun tell(copiedBytes: Long) {
        scope.launch {
            try {
                events.onZipProgress(copiedBytes)
            } catch (e: BridgeError) {
                // No Dart listener: the screen is closing, which also stops the export.
                Log.w(TAG, "Progress not delivered: ${e.message}")
            }
        }
    }

    private fun open(mediaStoreId: Long) =
        resolver.openInputStream(MediaStoreSongFileStore.uriOf(mediaStoreId))
            ?: throw FileNotFoundException("No song file $mediaStoreId")

    private fun sizeOf(mediaStoreId: Long): Long? =
        try {
            resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(mediaStoreId), "r")
                ?.use { descriptor -> descriptor.statSize.takeIf { it >= 0 } }
        } catch (e: IOException) {
            null
        } catch (e: RuntimeException) {
            // SecurityException, or IllegalStateException from a storage that was taken out.
            null
        }

    companion object {
        private const val TAG = "SongZipBridge"
        private const val PROGRESS_STEPS = 200

        // One zip at a time in the process, also across a screen that closed and opened again.
        private val oneAtATime = Mutex()

        // Error codes the Dart side turns into SongZipException (lib/platform/song_zip_service.dart).
        // The details of `zip-song-unreadable` are the song's name in the zip.
        const val BUSY_CODE = "zip-busy"
        const val CANCELLED_CODE = "zip-cancelled"

        fun codeOf(problem: ZipProblem): String = when (problem) {
            ZipProblem.FOLDER_UNAVAILABLE -> "zip-folder-unavailable"
            ZipProblem.NO_SPACE -> "zip-no-space"
            ZipProblem.TOO_LARGE -> "zip-too-large"
            ZipProblem.SONG_UNREADABLE -> "zip-song-unreadable"
            ZipProblem.WRITE_FAILED -> "zip-write-failed"
        }
    }
}
