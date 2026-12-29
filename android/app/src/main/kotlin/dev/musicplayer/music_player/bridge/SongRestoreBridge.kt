package dev.musicplayer.music_player.bridge

import android.content.Context
import android.net.Uri
import dev.musicplayer.music_player.fullbackup.FullBackupOpener
import dev.musicplayer.music_player.fullbackup.FullBackupWork
import dev.musicplayer.music_player.fullbackup.MusicListLimits
import dev.musicplayer.music_player.fullbackup.PickedBackup
import dev.musicplayer.music_player.fullbackup.PlacedSong
import dev.musicplayer.music_player.fullbackup.RestoreCounts
import dev.musicplayer.music_player.fullbackup.RestoreLimits
import dev.musicplayer.music_player.fullbackup.SongOutcome
import dev.musicplayer.music_player.fullbackup.SongProblem
import dev.musicplayer.music_player.fullbackup.SongRestoreEnding
import dev.musicplayer.music_player.fullbackup.SongRestoreJobs
import dev.musicplayer.music_player.fullbackup.SongRestoreOrder
import dev.musicplayer.music_player.fullbackup.SongRestoreState
import dev.musicplayer.music_player.fullbackup.WaitingRestoreNote
import dev.musicplayer.music_player.system.BackupFolderFiles
import dev.musicplayer.music_player.system.ExportFolderUnavailableException
import dev.musicplayer.music_player.system.PickedFileCopies
import java.io.File
import java.io.IOException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.withContext

/** Songs back from a full backup. Main thread. The restore goes on when this bridge is closed with its screen. */
class SongRestoreBridge(
    private val jobs: SongRestoreJobs,
    private val waiting: WaitingRestoreNote,
    /** [FullBackupOpener.open]; blocks. */
    private val open: (Uri, RestoreLimits) -> PickedBackup,
    /** [BackupFolderFiles.addressOf]; blocks. */
    private val addressOf: (Uri, String) -> Uri?,
    /** [SongRestoreEvents.onSongRestoreChanged]; returns when Flutter has taken it. */
    tell: suspend (SongRestoreStateData) -> Unit,
) : SongRestoreHostApi {
    private val scope: CoroutineScope = MainScope()
    private val teller = JobStateTeller(jobs, scope, { dataOf(it) }, tell)

    init {
        teller.begin()
    }

    override fun canRestoreSongs(): Boolean = SongRestoreJobs.canRestoreSongs

    override suspend fun addressInFolder(treeUri: String, fileName: String): String? = onDisk {
        addressOf(Uri.parse(treeUri), fileName)?.toString()
    }

    override suspend fun openBackup(uri: String, limits: SongRestoreLimitsData): OpenedBackupData = onDisk {
        when (val backup = open(Uri.parse(uri), limitsOf(limits))) {
            is PickedBackup.Full -> OpenedBackupData(
                OpenedBackupKind.FULL,
                backup.smallZip.path,
                dataOf(backup.counts),
                backup.damagedFiles.toList(),
                neverInBackup = backup.leftOut.size.toLong(),
            )
            PickedBackup.Small -> withoutSongs(OpenedBackupKind.SMALL)
            PickedBackup.NoBackup -> withoutSongs(OpenedBackupKind.NO_BACKUP)
            PickedBackup.Damaged -> withoutSongs(OpenedBackupKind.DAMAGED)
            PickedBackup.NewerVersion -> withoutSongs(OpenedBackupKind.NEWER_VERSION)
            PickedBackup.NotSeekable -> withoutSongs(OpenedBackupKind.NOT_SEEKABLE)
        }
    }

    override suspend fun startRestore(request: SongRestoreRequestData): Boolean = teller.start {
        if (!SongRestoreJobs.canRestoreSongs) throw BridgeError(ERROR_CODE, "This Android version lets the app add no songs", null)
        if (jobs.isBusy) return@start false
        onDisk {
            val id = waiting.begin(File(request.smallZipPath))
            jobs.start(SongRestoreOrder(id, Uri.parse(request.uri), request.songCount.toInt(), limitsOf(request.limits)))
        }
    }

    override suspend fun stopRestore() = teller.stop()

    override suspend fun restoreState(): SongRestoreStateData? = teller.state()

    override suspend fun forgetRestoreEnd() = teller.forgetEnd()

    override suspend fun unfinishedRestore(): UnfinishedRestoreData? = onDisk {
        waiting.read()?.let {
            UnfinishedRestoreData(
                it.id,
                it.smallZip.path,
                it.pieceCount.toLong(),
                added = it.added.toLong(),
                hereAlready = it.hereAlready.toLong(),
                leftOut = it.leftOut.toLong(),
            )
        }
    }

    override suspend fun placedSongs(id: String, index: Long): List<PlacedSongData> = onDisk {
        waiting.songs(id, index.toInt()).map(::dataOf)
    }

    override suspend fun forgetUnfinishedRestore(id: String) = onDisk { waiting.forget(id) }

    fun close() = scope.cancel()

    companion object {
        private const val ERROR_CODE = "song-restore"

        fun create(context: Context, events: SongRestoreEvents) = SongRestoreBridge(
            FullBackupWork.restoreJobs(context),
            FullBackupWork.waitingRestore(context),
            { uri, limits -> FullBackupOpener(context, limits).open(uri) },
            BackupFolderFiles(context.contentResolver, PickedFileCopies(context.contentResolver, context.cacheDir))::addressOf,
            events::onSongRestoreChanged,
        )

        private suspend fun <T> onDisk(work: () -> T): T = withContext(Dispatchers.IO) {
            try {
                work()
            } catch (e: IOException) {
                throw BridgeError(phoneFullCodeOr(ERROR_CODE, e), e.message, null)
            } catch (e: ExportFolderUnavailableException) {
                throw BridgeError(ERROR_CODE, e.message, null)
            }
        }

        private fun limitsOf(limits: SongRestoreLimitsData): RestoreLimits {
            val zip = FullBackupBridge.limitsOf(limits.zip)
            return RestoreLimits(
                zip,
                MusicListLimits(limits.maxMusicListBytes, maxSongs = zip.maxEntries, zip.names),
                smallFileBytes = mapOf(
                    "backup.json" to limits.maxBackupBytes,
                    "analysis.json" to limits.maxAnalysisBytes,
                    "embeddings.bin" to limits.maxEmbeddingsBytes,
                    "chords.json" to limits.maxChordsBytes,
                ),
            )
        }

        private fun withoutSongs(kind: OpenedBackupKind) =
            OpenedBackupData(kind, smallZipPath = null, counts = null, damagedFiles = emptyList(), neverInBackup = 0)

        private fun dataOf(counts: RestoreCounts) = SongRestoreCountsData(
            toAdd = counts.toAdd.toLong(),
            hereAlready = counts.hereAlready.toLong(),
            inTheWay = counts.inTheWay.toLong(),
            twins = counts.twins.toLong(),
            notRestorable = counts.notRestorable.toLong(),
            toOtherFolder = counts.toOtherFolder.toLong(),
            songBytes = counts.songBytes,
            neededBytes = counts.neededBytes,
            freeBytes = counts.freeBytes,
            hasRoom = counts.hasRoom,
        )

        private fun dataOf(state: SongRestoreState): SongRestoreStateData = when (state) {
            is SongRestoreState.Running -> SongRestoreStateData(
                songsDone = state.songsDone.toLong(),
                songCount = state.songCount.toLong(),
                percent = state.percent.toLong(),
            )
            is SongRestoreState.Ended -> {
                val noRoom = state.ending as? SongRestoreEnding.NoRoom
                SongRestoreStateData(
                    end = dataOf(state.ending),
                    addedSongs = state.addedSongs?.toLong(),
                    neededBytes = noRoom?.neededBytes,
                    freeBytes = noRoom?.freeBytes,
                )
            }
        }

        private fun dataOf(ending: SongRestoreEnding): SongRestoreEndData = when (ending) {
            SongRestoreEnding.SongsBack -> SongRestoreEndData.SONGS_BACK
            is SongRestoreEnding.NoRoom -> SongRestoreEndData.NO_ROOM
            SongRestoreEnding.ZipGone -> SongRestoreEndData.ZIP_GONE
            SongRestoreEnding.Stopped -> SongRestoreEndData.STOPPED
            SongRestoreEnding.CutOff -> SongRestoreEndData.CUT_OFF
            is SongRestoreEnding.Failed -> SongRestoreEndData.FAILED
        }

        private fun dataOf(song: PlacedSong): PlacedSongData = when (val outcome = song.outcome) {
            is SongOutcome.Here -> PlacedSongData(song.path, pathHere = outcome.path, isNew = outcome.isNew)
            is SongOutcome.Missing ->
                PlacedSongData(song.path, isNew = false, reason = reasonOf(outcome.problem), fileInTheWay = outcome.fileInTheWay)
        }

        private fun reasonOf(problem: SongProblem): SongLeftOutReason = when (problem) {
            SongProblem.DAMAGED -> SongLeftOutReason.DAMAGED
            SongProblem.NOT_A_SONG -> SongLeftOutReason.NO_SONG
            SongProblem.NOT_SUPPORTED -> SongLeftOutReason.NOT_SUPPORTED
            SongProblem.IN_THE_WAY -> SongLeftOutReason.IN_THE_WAY
            SongProblem.WRITE_FAILED -> SongLeftOutReason.WRITE_FAILED
            SongProblem.NEVER_IN_BACKUP -> SongLeftOutReason.NEVER_IN_BACKUP
            // Only in a restore that did not get to its end, and such a one leaves no list.
            SongProblem.NOT_REACHED -> SongLeftOutReason.WRITE_FAILED
        }
    }
}
