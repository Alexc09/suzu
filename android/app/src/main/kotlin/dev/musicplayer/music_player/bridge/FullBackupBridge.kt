package dev.musicplayer.music_player.bridge

import android.content.Context
import android.net.Uri
import android.provider.DocumentsContract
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
import kotlinx.coroutines.withContext

/** Full backups. Main thread. The backup goes on when this bridge is closed with its screen. */
class FullBackupBridge(
    private val jobs: FullBackupJobs,
    /** [FullBackupNotes.takeSmallZip]; blocks. */
    private val takeSmallZip: (File) -> File,
    /** [ExportFolderWriter.describe]; blocks. */
    private val describe: (Uri) -> PickedFolder,
    /** [FullBackupEvents.onFullBackupChanged]; returns when Flutter has taken it. */
    tell: suspend (FullBackupStateData) -> Unit,
) : FullBackupHostApi {
    private val scope: CoroutineScope = MainScope()

    private val teller = JobStateTeller(jobs, scope, ::dataOf, tell)

    /** The last picked folder, as its name takes a question to its provider. */
    @Volatile private var described: PickedFolder? = null

    init {
        teller.begin()
    }

    override suspend fun startBackup(request: FullBackupRequestData): Boolean = teller.start {
        if (jobs.isBusy) return@start false
        val treeUri = Uri.parse(request.treeUri)
        if (!DocumentsContract.isTreeUri(treeUri)) throw BridgeError(ERROR_CODE, "This is no picked folder", null)
        val smallZip = try {
            takeSmallZip(File(request.smallZipPath))
        } catch (e: IOException) {
            throw BridgeError(ERROR_CODE, "The small backup can't be taken over: ${e.message}", null)
        }
        val songs = request.songs.map { BackupSong(it.mediaStoreId, it.path, it.title, it.isMissing) }
        val order = FullBackupRequest(treeUri, smallZip, songs, request.songBytes, request.maxMusicListBytes)
        jobs.start(FullBackupOrder(order, limitsOf(request.limits)))
    }

    override suspend fun stop() = teller.stop()

    override suspend fun state(): FullBackupStateData? = teller.state()

    override suspend fun forgetEnd() = teller.forgetEnd()

    fun close() = scope.cancel()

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
        private const val ERROR_CODE = "full-backup"

        fun create(context: Context, events: FullBackupEvents) = FullBackupBridge(
            FullBackupWork.jobs(context),
            FullBackupNotes(context)::takeSmallZip,
            ExportFolderWriter(context.contentResolver)::describe,
            events::onFullBackupChanged,
        )

        internal fun limitsOf(limits: FullBackupLimitsData) = ZipDirectoryLimits(
            maxEntries = limits.maxEntries.toInt(),
            maxListBytes = limits.maxListBytes,
            names = ZipNameRules(maxPartBytes = limits.maxNamePartBytes.toInt(), maxParts = limits.maxNameParts.toInt()),
        )
    }
}
