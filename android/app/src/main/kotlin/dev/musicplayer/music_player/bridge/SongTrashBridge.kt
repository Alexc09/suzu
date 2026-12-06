package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.system.PickerBusyException
import dev.musicplayer.music_player.trash.MediaManagement
import dev.musicplayer.music_player.trash.SongTrash
import dev.musicplayer.music_player.trash.TrashOutcome
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Flutter's "Delete from phone" and its Undo: song files go to Android's trash and back. The
 * media store reads and writes run off the main thread; the prompt itself is shown from the main
 * thread. "Media management" (Settings › Library › Delete without asking) lets Android skip
 * that prompt.
 */
class SongTrashBridge(
    private val trash: SongTrash,
    private val mediaManagement: MediaManagement,
    private val ioDispatcher: CoroutineDispatcher = Dispatchers.IO,
) : SongTrashHostApi {
    override suspend fun moveToTrash(mediaStoreIds: List<Long>): SongTrashResult =
        run { trash.moveToTrash(mediaStoreIds) }

    override suspend fun restoreFromTrash(mediaStoreIds: List<Long>): SongTrashResult =
        run { trash.restoreFromTrash(mediaStoreIds) }

    override fun getMediaManagementAccess(): MediaManagementAccess =
        when (mediaManagement.access()) {
            MediaManagement.Access.NOT_AVAILABLE -> MediaManagementAccess.NOT_AVAILABLE
            MediaManagement.Access.OFF -> MediaManagementAccess.OFF
            MediaManagement.Access.ON -> MediaManagementAccess.ON
        }

    override suspend fun openMediaManagementSettings() = mediaManagement.openSettings()

    private suspend fun run(change: suspend () -> TrashOutcome): SongTrashResult {
        val outcome = try {
            withContext(ioDispatcher) { change() }
        } catch (e: PickerBusyException) {
            throw BridgeError(SystemBridge.PICKER_BUSY_CODE, e.message, null)
        }
        return SongTrashResult(outcome.changedIds, outcome.isSupported)
    }
}
