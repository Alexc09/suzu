package dev.musicplayer.music_player.bridge

import android.content.ContentResolver
import android.os.Build
import dev.musicplayer.music_player.system.PickerBusyException
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import dev.musicplayer.music_player.tageditor.SafeTagWrite
import dev.musicplayer.music_player.tageditor.SongFileStore
import dev.musicplayer.music_player.tageditor.TagFileRules
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Flutter's tag editor calls: read a song's tags, ask for write access, write one file safely. */
class TagEditorBridge(
    private val resolver: ContentResolver,
    private val files: SongFileStore,
    private val tagLib: TagLibTagWriter,
    private val safeWrite: SafeTagWrite,
    private val access: TagWriteAccess,
    private val rescan: MediaRescan,
    private val ioDispatcher: CoroutineDispatcher = Dispatchers.IO,
) : TagEditorHostApi {

    override suspend fun readTags(mediaStoreIds: List<Long>): List<SongFileTags> =
        withContext(ioDispatcher) { mediaStoreIds.map(::readOne) }

    private fun readOne(id: Long): SongFileTags {
        val song = files.find(id) ?: return SongFileTags(id, emptyMap(), TagFileProblem.FILE_NOT_FOUND)
        TagFileRules.problemBeforeWriting(song.displayName, Build.VERSION.SDK_INT)?.let {
            return SongFileTags(id, emptyMap(), it)
        }
        val tags = try {
            resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(id), "r")?.use(tagLib::readEditable)
        } catch (e: Exception) {
            // Any failure to open or parse the file means "can't read", shown per song.
            null
        }
        return SongFileTags(id, tags ?: emptyMap(), if (tags == null) TagFileProblem.READ_FAILED else null)
    }

    override suspend fun requestWriteAccess(mediaStoreIds: List<Long>): List<Long> =
        try {
            if (access.request(mediaStoreIds.map(MediaStoreSongFileStore::uriOf))) mediaStoreIds else emptyList()
        } catch (e: PickerBusyException) {
            throw BridgeError(SystemBridge.PICKER_BUSY_CODE, e.message, null)
        }

    override suspend fun writeTags(edit: SongTagEdit): SongTagWriteResult {
        val id = edit.mediaStoreId
        if (Build.VERSION.SDK_INT < TagFileRules.FIRST_WRITABLE_SDK) {
            return SongTagWriteResult(id, TagFileProblem.ANDROID_TOO_OLD)
        }
        if (!access.isGranted(MediaStoreSongFileStore.uriOf(id))) {
            return SongTagWriteResult(id, TagFileProblem.ACCESS_DENIED)
        }
        val problem = withContext(ioDispatcher) { safeWrite.write(id, edit.newTags) }
        if (problem == null) {
            files.find(id)?.let { rescan.rescan(it.dataPath) }
        }
        return SongTagWriteResult(id, problem)
    }
}
