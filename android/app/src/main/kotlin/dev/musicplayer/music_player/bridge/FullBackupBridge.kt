package dev.musicplayer.music_player.bridge

import android.content.Context
import android.net.Uri
import android.provider.DocumentsContract
import android.util.Log
import dev.musicplayer.music_player.fullbackup.BackupSong
import dev.musicplayer.music_player.fullbackup.FullBackupEnd
import dev.musicplayer.music_player.fullbackup.FullBackupJobs
import dev.musicplayer.music_player.fullbackup.FullBackupNotes
import dev.musicplayer.music_player.fullbackup.FullBackupOrder
import dev.musicplayer.music_player.fullbackup.FullBackupRequest
import dev.musicplayer.music_player.fullbackup.FullBackupState
import dev.musicplayer.music_player.fullbackup.FullBackupWork
import dev.musicplayer.music_player.fullbackup.LeftOutSong
import dev.musicplayer.music_player.fullbackup.ZipDirectoryLimits
import dev.musicplayer.music_player.fullbackup.ZipNameRules
import dev.musicplayer.music_player.system.ExportFolderWriter
import dev.musicplayer.music_player.system.PickedFolder
import java.io.File
import java.io.IOException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/** Full backups. Main thread. The backup goes on when this bridge is closed with its screen. */
class FullBackupBridge(
    private val jobs: FullBackupJobs,
    /** [FullBackupNotes.takeSmallZip]; blocks. */
    private val takeSmallZip: (File) -> File,
    /** [ExportFolderWriter.describe]; blocks. */
    private val describe: (Uri) -> PickedFolder,
    /** [FullBackupEvents.onFullBackupChanged]; returns when Flutter has taken it. */
    private val tell: suspend (FullBackupStateData) -> Unit,
) : FullBackupHostApi {
    private val scope: CoroutineScope = MainScope()

    /** Start, stop and forgetEnd, in the order they came. */
    private val oneAtATime = Mutex()

    private val telling = Mutex()

    /** The state that Flutter got last. */
    private var told: FullBackupState? = null

    /** The last picked folder, as its name takes a question to its provider. */
    @Volatile private var described: PickedFolder? = null

    init {
        scope.launch { jobs.state.collect { tellNow() } }
    }

    override suspend fun startBackup(request: FullBackupRequestData): Boolean = oneAtATime.withLock {
        withContext(Dispatchers.IO) {
            if (jobs.state.value is FullBackupState.Running) return@withContext false
            val treeUri = Uri.parse(request.treeUri)
            if (!DocumentsContract.isTreeUri(treeUri)) throw BridgeError(ERROR_CODE, "This is no picked folder", null)
            val smallZip = try {
                takeSmallZip(File(request.smallZipPath))
            } catch (e: IOException) {
                throw BridgeError(ERROR_CODE, "The small backup can't be taken over: ${e.message}", null)
            }
            val songs = request.songs.map { BackupSong(it.mediaStoreId, it.path, it.title, it.isMissing) }
            jobs.start(FullBackupOrder(FullBackupRequest(treeUri, smallZip, songs, request.songBytes), limitsOf(request.limits)))
        }
    }

    override suspend fun stop() = oneAtATime.withLock {
        withContext(Dispatchers.IO) { jobs.stop() }
        jobs.state.first { it !is FullBackupState.Running }
        tellNow()
    }

    override suspend fun state(): FullBackupStateData? {
        withContext(Dispatchers.IO) { jobs.readNotedEnd() }
        // In turn with the messages, so that an older one never comes after this answer.
        return telling.withLock {
            val state = jobs.state.value
            told = state
            state?.let { dataOf(it) }
        }
    }

    override suspend fun forgetEnd() = oneAtATime.withLock { withContext(Dispatchers.IO) { jobs.forgetEnd() } }

    fun close() = scope.cancel()

    /**
     * Sends the newest state unless Flutter has it. Never the one a caller has seen: by the time it is this caller's
     * turn, an end may have been sent, and a step must not follow it.
     */
    private suspend fun tellNow() = telling.withLock {
        val state = jobs.state.value
        // By identity: two backups can end alike.
        if (state == null || state === told) return@withLock
        told = state
        try {
            tell(dataOf(state))
        } catch (e: BridgeError) {
            // Flutter does not listen (yet); it asks for the state when it does.
            told = null
            Log.w(TAG, "State not delivered: ${e.message}")
        }
    }

    private suspend fun dataOf(state: FullBackupState): FullBackupStateData {
        val folder = state.treeUri?.let { folderOf(it) }
        return when (state) {
            is FullBackupState.Running ->
                dataOf(end = null, folder, state.songCount, songsDone = state.songsDone, percent = state.percent.takeIf { state.isWriting })
            is FullBackupState.Ended -> dataOf(state.end, folder)
        }
    }

    private fun dataOf(end: FullBackupEnd, folder: ExportFolder?): FullBackupStateData = when (end) {
        is FullBackupEnd.Saved -> dataOf(
            FullBackupEndData.SAVED, folder, end.songCount, fileName = end.fileName, savedBytes = end.bytes, leftOut = end.leftOut,
        )
        is FullBackupEnd.NoRoom ->
            dataOf(FullBackupEndData.NO_ROOM, folder, neededBytes = end.neededBytes, freeBytes = end.freeBytes)
        is FullBackupEnd.CardLimit -> dataOf(FullBackupEndData.CARD_LIMIT, folder, neededBytes = end.neededBytes)
        FullBackupEnd.FolderGone -> dataOf(FullBackupEndData.FOLDER_GONE, folder)
        is FullBackupEnd.NoSongReadable -> dataOf(FullBackupEndData.NO_SONG_READABLE, folder, leftOut = end.leftOut)
        FullBackupEnd.Stopped -> dataOf(FullBackupEndData.STOPPED, folder)
        is FullBackupEnd.CutOff -> dataOf(FullBackupEndData.CUT_OFF, folder, fileName = end.fileName)
        is FullBackupEnd.Failed -> dataOf(FullBackupEndData.FAILED, folder)
    }

    private fun dataOf(
        end: FullBackupEndData?,
        folder: ExportFolder?,
        songCount: Int? = null,
        songsDone: Int? = null,
        percent: Int? = null,
        fileName: String? = null,
        savedBytes: Long? = null,
        leftOut: List<LeftOutSong> = emptyList(),
        neededBytes: Long? = null,
        freeBytes: Long? = null,
    ) = FullBackupStateData(
        end = end,
        folder = folder,
        songCount = songCount?.toLong(),
        songsDone = songsDone?.toLong(),
        percent = percent?.toLong(),
        fileName = fileName,
        savedBytes = savedBytes,
        leftOut = leftOut.map { FullBackupLeftOutData(it.path, it.title, it.reason) },
        neededBytes = neededBytes,
        freeBytes = freeBytes,
    )

    private suspend fun folderOf(treeUri: Uri): ExportFolder {
        val folder = described?.takeIf { it.treeUri == treeUri }
            ?: withContext(Dispatchers.IO) { describe(treeUri) }.also { described = it }
        return ExportFolder(folder.treeUri.toString(), folder.storageRoot, folder.relativePath, folder.label)
    }

    companion object {
        private const val TAG = "FullBackupBridge"
        private const val ERROR_CODE = "full-backup"

        fun create(context: Context, events: FullBackupEvents) = FullBackupBridge(
            FullBackupWork.jobs(context),
            FullBackupNotes(context)::takeSmallZip,
            ExportFolderWriter(context.contentResolver)::describe,
            events::onFullBackupChanged,
        )

        private fun limitsOf(limits: FullBackupLimitsData) = ZipDirectoryLimits(
            maxEntries = limits.maxEntries.toInt(),
            maxListBytes = limits.maxListBytes,
            names = ZipNameRules(maxPartBytes = limits.maxNamePartBytes.toInt(), maxParts = limits.maxNameParts.toInt()),
        )
    }
}
