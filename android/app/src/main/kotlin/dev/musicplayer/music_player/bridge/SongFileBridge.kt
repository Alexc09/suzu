package dev.musicplayer.music_player.bridge

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.util.Log
import dev.musicplayer.music_player.songfile.AndroidSongs
import dev.musicplayer.music_player.songfile.SongFileFailedException
import dev.musicplayer.music_player.songfile.SongFileJobs
import dev.musicplayer.music_player.songfile.SongFileOrder
import dev.musicplayer.music_player.songfile.SongFilePlan
import dev.musicplayer.music_player.songfile.SongFilePlanner
import dev.musicplayer.music_player.songfile.SongFileProblem
import dev.musicplayer.music_player.songfile.SongFileRoom
import dev.musicplayer.music_player.songfile.SongFileSound
import dev.musicplayer.music_player.songfile.SongFileStart
import dev.musicplayer.music_player.songfile.SongFileState
import dev.musicplayer.music_player.songfile.SongFileTarget
import dev.musicplayer.music_player.songfile.SongFileTargets
import dev.musicplayer.music_player.songfile.SongFileWork
import dev.musicplayer.music_player.songfile.UnfinishedSongFiles
import dev.musicplayer.music_player.system.ExportFolderWriter
import dev.musicplayer.music_player.system.PickedFolder
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.util.Locale

/** What the media store or the file itself says about a song; null when it says nothing. */
data class SongFileFacts(val fileName: String?, val bytes: Long?)

/** The phone as [SongFileBridge] needs it. Every function blocks. */
interface SongFilePhone {
    /** What the player would play the song with at this moment. */
    fun soundNow(mediaStoreId: Long, withEqualizer: Boolean): SongFileSound

    fun plan(song: Uri, treeUri: Uri?, sound: SongFileSound): SongFilePlan

    fun factsOf(song: Uri): SongFileFacts

    /** Null for Music/Suzu on an Android where the app can't write there. */
    fun targetOf(treeUri: Uri?): SongFileTarget?

    fun describe(treeUri: Uri): PickedFolder

    fun takeInterrupted(): String?
}

/** "Save as a song file". Main thread. The save goes on when this bridge is closed with its screen. */
class SongFileBridge(
    private val jobs: SongFileJobs,
    private val phone: SongFilePhone,
    /** [SongFileEvents.onSongFileStatus]; returns when Flutter has taken it. */
    private val tell: suspend (SongFileStatusData) -> Unit,
) : SongFileHostApi {
    private val scope: CoroutineScope = MainScope()

    /** Start, cancel and closed, in the order they came. */
    private val oneAtATime = Mutex()

    private val telling = Mutex()

    /**
     * An end from before this screen was opened is news only if no screen has heard of it. Cancelled is none: the user
     * did that in the notification.
     */
    private var told: SongFileState? =
        jobs.state.value.takeIf { it === jobs.toldEnd || it is SongFileState.Cancelled }

    /** The last picked folder, as its name takes a question to its provider. */
    @Volatile private var described: PickedFolder? = null

    init {
        scope.launch { jobs.state.collect { tellNow() } }
    }

    override suspend fun plan(mediaStoreId: Long, treeUri: String?): SongFilePlanData = withContext(Dispatchers.IO) {
        val song = MediaStoreSongFileStore.uriOf(mediaStoreId)
        // The equalizer changes nothing about the size.
        val plan = checkedPlan(song, treeUri?.let(Uri::parse), phone.soundNow(mediaStoreId, withEqualizer = false))
        val kind = plan.kind
        SongFilePlanData(
            extension = kind?.ending ?: endingOf(phone.factsOf(song).fileName),
            kbps = kind?.kbps?.toLong(),
            // A song that does not say how long it is: its own size is the best guess.
            expectedBytes = plan.bytes ?: if (kind == null) 0 else phone.factsOf(song).bytes ?: 0,
            neededBytes = plan.neededBytes ?: 0,
            freeBytes = plan.freeBytes,
            problem = plan.problem?.toBridge(),
        )
    }

    override suspend fun namesIn(treeUri: String?): List<String> = withContext(Dispatchers.IO) {
        try {
            // No way to write to Music/Suzu: the plan says so, and there are no names to compare with.
            phone.targetOf(treeUri?.let(Uri::parse))?.names().orEmpty()
        } catch (e: SongFileFailedException) {
            throw errorOf(e.problem, e.message)
        } catch (e: IllegalArgumentException) {
            throw errorOf(SongFileProblem.FOLDER_UNAVAILABLE, e.message)
        }
    }

    override suspend fun start(request: SongFileRequestData): Boolean = oneAtATime.withLock {
        if (jobs.state.value is SongFileState.Running) return false
        // The state forgets the last end when a new save starts.
        tellNow()
        withContext(Dispatchers.IO) {
            val sound = phone.soundNow(request.mediaStoreId, request.withEqualizer)
            val song = MediaStoreSongFileStore.uriOf(request.mediaStoreId)
            val treeUri = request.treeUri?.let(Uri::parse)
            val plan = checkedPlan(song, treeUri, sound)
            plan.problem?.let { throw errorOf(it, "The song can't be saved now") }
            val ending = checkNotNull(plan.kind) { "A plan without a problem has a kind" }.ending
            val fileName = "${request.nameWithoutExtension}.$ending"
            val started = if (jobs.hasFinishedFileOf(song, request.withEqualizer, ending)) {
                jobs.tryAgain(fileName, treeUri)
            } else {
                jobs.start(SongFileOrder(song, fileName, treeUri, sound, request.withEqualizer), request.songId, request.title)
            }
            started is SongFileStart.Started
        }
    }

    override suspend fun cancel() = oneAtATime.withLock {
        jobs.cancel()
        jobs.state.first { it !is SongFileState.Running }
        tellNow()
    }

    override suspend fun getStatus(): SongFileStatusData? {
        // The end that came while no screen was open: Flutter did not listen yet when this bridge was made.
        tellNow()
        return (jobs.state.value as? SongFileState.Running)?.let { statusOf(it) }
    }

    override suspend fun closed() = oneAtATime.withLock { withContext(Dispatchers.IO) { jobs.closed() } }

    override suspend fun takeInterrupted(): String? = withContext(Dispatchers.IO) { phone.takeInterrupted() }

    fun close() = scope.cancel()

    /**
     * Sends the newest state unless it was sent. Never the one a caller has seen: by the time it is this caller's turn,
     * an end may have been sent, and a step must not follow it.
     */
    private suspend fun tellNow() = telling.withLock {
        val state = jobs.state.value
        // By identity: two saves can end alike.
        if (state == null || state === told) return@withLock
        told = state
        try {
            tell(statusOf(state))
            if (state !is SongFileState.Running) jobs.toldEnd = state
        } catch (e: BridgeError) {
            // Flutter does not listen (yet); it asks for the status when it does.
            told = null
            Log.w(TAG, "Status not delivered: ${e.message}")
        }
    }

    /** What is wrong with the song comes first: another folder would not help. */
    private fun checkedPlan(song: Uri, treeUri: Uri?, sound: SongFileSound): SongFilePlan {
        if (treeUri != null && !isTree(treeUri)) return SongFilePlan(problem = SongFileProblem.FOLDER_UNAVAILABLE)
        val plan = phone.plan(song, treeUri, sound)
        if (plan.kind == null || phone.targetOf(treeUri)?.isAvailable() == true) return plan
        return plan.copy(problem = SongFileProblem.FOLDER_UNAVAILABLE)
    }

    private suspend fun statusOf(state: SongFileState): SongFileStatusData {
        val saved = (state as? SongFileState.Saved)?.file
        return SongFileStatusData(
            songId = state.songId,
            fileName = saved?.fileName ?: state.fileName,
            percent = when (state) {
                is SongFileState.Running -> state.percent?.toLong()
                is SongFileState.Saved -> WHOLE_PERCENT
                is SongFileState.Failed, is SongFileState.Cancelled -> null
            },
            isRunning = state is SongFileState.Running,
            problem = (state as? SongFileState.Failed)?.problem?.toBridge(),
            savedMediaStoreId = saved?.mediaStoreId,
            savedBytes = saved?.bytes,
            folder = state.treeUri?.let { folderOf(it) },
            hasEqualizer = state.withEqualizer,
        )
    }

    private suspend fun folderOf(treeUri: Uri): ExportFolder {
        val folder = described?.takeIf { it.treeUri == treeUri }
            ?: withContext(Dispatchers.IO) { phone.describe(treeUri) }.also { described = it }
        return ExportFolder(folder.treeUri.toString(), folder.storageRoot, folder.relativePath, folder.label)
    }

    companion object {
        private const val TAG = "SongFileBridge"
        private const val ERROR_CODE = "song-file"
        private const val WHOLE_PERCENT = 100L

        fun create(context: Context, events: SongFileEvents) =
            SongFileBridge(SongFileWork.jobs(context), AndroidSongFilePhone(context), events::onSongFileStatus)

        private fun errorOf(problem: SongFileProblem, message: String?) = BridgeError(ERROR_CODE, message, problem.toBridge())

        private fun isTree(uri: Uri) = DocumentsContract.isTreeUri(uri)

        private fun endingOf(fileName: String?) = fileName.orEmpty().substringAfterLast('.', missingDelimiterValue = "").lowercase(Locale.ROOT)

        private fun SongFileProblem.toBridge() = when (this) {
            SongFileProblem.NAME_TAKEN -> SongFileProblemData.NAME_TAKEN
            SongFileProblem.NO_SPACE -> SongFileProblemData.NO_SPACE
            SongFileProblem.FOLDER_UNAVAILABLE -> SongFileProblemData.FOLDER_UNAVAILABLE
            SongFileProblem.SONG_UNREADABLE -> SongFileProblemData.SONG_UNREADABLE
            SongFileProblem.NOT_SUPPORTED -> SongFileProblemData.NOT_SUPPORTED
            SongFileProblem.TOO_LARGE -> SongFileProblemData.TOO_LARGE
            SongFileProblem.WRITE_FAILED -> SongFileProblemData.WRITE_FAILED
        }
    }
}

private class AndroidSongFilePhone(private val context: Context) : SongFilePhone {
    private val resolver: ContentResolver = context.contentResolver
    private val planner = SongFilePlanner(AndroidSongs(context), SongFileRoom(UnfinishedSongFiles(context).privateFolder)::check)
    private val targets = SongFileTargets(resolver, context.packageName)
    private val folders = ExportFolderWriter(resolver)

    override fun soundNow(mediaStoreId: Long, withEqualizer: Boolean) = SongFileSound.playingNow(context, mediaStoreId, withEqualizer)

    override fun plan(song: Uri, treeUri: Uri?, sound: SongFileSound) = planner.plan(song, treeUri, sound)

    override fun factsOf(song: Uri): SongFileFacts =
        try {
            resolver.query(song, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use {
                if (it.moveToFirst()) SongFileFacts(it.getString(0), if (it.isNull(1)) null else it.getLong(1)) else null
            }
        } catch (e: RuntimeException) {
            // No permission, or a storage that was taken out: the plan has found the song unreadable too.
            null
        } ?: SongFileFacts(null, null)

    override fun targetOf(treeUri: Uri?) = targets.of(treeUri)

    override fun describe(treeUri: Uri) = folders.describe(treeUri)

    override fun takeInterrupted() = SongFileWork.takeInterrupted(context)
}
