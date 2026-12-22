package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongFileUsers
import dev.musicplayer.music_player.songwrite.SongWriteResult
import dev.musicplayer.music_player.system.PickerBusyException
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Songs the app's end broke while it wrote them: finds them and puts the old file back. */
class SongRescueBridge(
    private val songWrite: SafeSongWrite,
    private val access: TagWriteAccess,
    private val rescan: MediaRescan,
    private val users: SongFileUsers,
) : SongRescueHostApi {
    override suspend fun findBrokenSongs(): List<BrokenSong> = withContext(Dispatchers.IO) {
        songWrite.findBroken().map { BrokenSong(it.mediaStoreId, it.displayName, it.dataPath) }
    }

    override suspend fun putSongBack(mediaStoreId: Long): SongPutBackResult {
        // No song: its file is gone, so there is nothing to ask for and the copy is rescued.
        val song = withContext(Dispatchers.IO) { songWrite.songToPutBack(mediaStoreId) }
        if (song != null && !isAllowed(song.mediaStoreId)) return SongPutBackResult(SongPutBackOutcome.ACCESS_DENIED)
        val (result, otherFilePath) = withContext(Dispatchers.IO) { songWrite.putBack(mediaStoreId, users) }
        song?.let { rescan.rescan(it.dataPath) }
        return when (result) {
            SongWriteResult.LeftAsItWas -> SongPutBackResult(SongPutBackOutcome.PUT_BACK, otherFilePath = otherFilePath)
            SongWriteResult.AccessDenied -> SongPutBackResult(SongPutBackOutcome.ACCESS_DENIED)
            is SongWriteResult.Broken -> SongPutBackResult(SongPutBackOutcome.FAILED, result.rescuedPath, otherFilePath)
            else -> error("putBack does not end in $result")
        }
    }

    private suspend fun isAllowed(mediaStoreId: Long): Boolean =
        try {
            access.request(listOf(MediaStoreSongFileStore.uriOf(mediaStoreId)))
        } catch (e: PickerBusyException) {
            // Another system screen is open; the app's sheet stays, so the user can tap again.
            false
        }
}
