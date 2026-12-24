package dev.musicplayer.music_player.bridge

import android.content.ContentResolver
import android.os.Build
import android.os.ParcelFileDescriptor
import android.util.Log
import dev.musicplayer.music_player.playback.CoverVersions
import dev.musicplayer.music_player.songwrite.SongFileType
import dev.musicplayer.music_player.system.PickerBusyException
import dev.musicplayer.music_player.tageditor.CoverPicker
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import dev.musicplayer.music_player.tageditor.PictureFiles
import dev.musicplayer.music_player.tageditor.SafeTagWrite
import dev.musicplayer.music_player.tageditor.SongFileInfo
import dev.musicplayer.music_player.tageditor.SongFileStore
import dev.musicplayer.music_player.tageditor.TagFileRules
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/** Flutter's tag editor calls: read a song's tags, ask for write access, write one file safely. */
class TagEditorBridge(
    private val resolver: ContentResolver,
    private val files: SongFileStore,
    private val tagLib: TagLibTagWriter,
    private val safeWrite: SafeTagWrite,
    private val access: TagWriteAccess,
    private val rescan: MediaRescan,
    private val pictureFiles: PictureFiles,
    private val coverPicker: CoverPicker? = null,
    /** Where a song whose name hides its type is copied for TagLib to read; null reads in place. */
    private val readDir: File? = null,
    private val ioDispatcher: CoroutineDispatcher = Dispatchers.IO,
) : TagEditorHostApi {

    override suspend fun readTags(mediaStoreIds: List<Long>): List<SongFileTags> =
        withContext(ioDispatcher) { mediaStoreIds.map(::readOne) }

    private fun readOne(id: Long): SongFileTags {
        val song = files.find(id) ?: return SongFileTags(id, emptyMap(), TagFileProblem.FILE_NOT_FOUND, 0)
        TagFileRules.problemBeforeWriting(song.displayName, Build.VERSION.SDK_INT)?.let {
            return SongFileTags(id, emptyMap(), it, 0)
        }
        val tags = try {
            readFile(song, tagLib::readEditable)
        } catch (e: Exception) {
            // Any failure to open or parse the file means "can't read", shown per song.
            null
        }
        return SongFileTags(
            id,
            tags?.properties ?: emptyMap(),
            if (tags == null) TagFileProblem.READ_FAILED else null,
            (tags?.pictureCount ?: 0).toLong(),
        )
    }

    /** Every picture in the song's file, as files. Throws when the song's file can't be read. */
    override suspend fun readPictures(mediaStoreId: Long): SongPictureFiles = withContext(ioDispatcher) {
        val song = files.find(mediaStoreId) ?: throw BridgeError(READ_FAILED_CODE, "no song $mediaStoreId", null)
        val pictures = readFile(song, tagLib::readPictures)
            ?: throw BridgeError(READ_FAILED_CODE, "can't open song $mediaStoreId", null)
        pictureFiles.write(pictures)
    }

    /**
     * Gives [read] the song's file. TagLib picks the format by the file's name, so a song whose
     * name hides what it holds (an M4A named `.mp3`) is read from a copy named by its real type.
     */
    private fun <T> readFile(song: SongFileInfo, read: (ParcelFileDescriptor) -> T): T? {
        val named = TagFileRules.extensionOf(song.displayName)
        val real = files.open(song).use { SongFileType.extensionOf(named, it) }
        if (real == named || readDir == null) {
            return resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(song.mediaStoreId), "r")?.use(read)
        }
        readDir.mkdirs()
        val copy = File(readDir, "read-${song.mediaStoreId}.$real")
        try {
            files.open(song).use { input -> copy.outputStream().use { input.copyTo(it) } }
            return ParcelFileDescriptor.open(copy, ParcelFileDescriptor.MODE_READ_ONLY).use(read)
        } finally {
            copy.delete()
        }
    }

    /** Android's photo picker; the picked image as a front cover, or null. */
    override suspend fun pickCoverImage(): FilePicture? =
        try {
            coverPicker?.pick()?.let(::filePictureOf)
        } catch (e: PickerBusyException) {
            throw BridgeError(SystemBridge.PICKER_BUSY_CODE, e.message, null)
        }

    override suspend fun requestWriteAccess(mediaStoreIds: List<Long>): List<Long> =
        try {
            if (access.request(mediaStoreIds.map(MediaStoreSongFileStore::uriOf))) mediaStoreIds else emptyList()
        } catch (e: PickerBusyException) {
            throw BridgeError(SystemBridge.PICKER_BUSY_CODE, e.message, null)
        }

    override suspend fun writeTags(edit: SongTagEdit): SongTagWriteResult =
        write(edit, edit.newPictures?.map(::coverPictureOf))

    private suspend fun write(edit: SongTagEdit, pictures: List<CoverPicture>?): SongTagWriteResult {
        val id = edit.mediaStoreId
        if (Build.VERSION.SDK_INT < TagFileRules.FIRST_WRITABLE_SDK) {
            return SongTagWriteResult(id, TagFileProblem.ANDROID_TOO_OLD)
        }
        if (!access.isGranted(MediaStoreSongFileStore.uriOf(id))) {
            return SongTagWriteResult(id, TagFileProblem.ACCESS_DENIED)
        }
        val (problem, rescuedPath) = withContext(ioDispatcher) { safeWrite.write(id, edit.newTags, pictures) }
        if (problem == null) {
            val song = try {
                files.find(id)
            } catch (e: RuntimeException) {
                // The file is changed: Flutter must hear that, or the song gets no Undo.
                Log.w(TAG, "Couldn't look up a song after its tags were saved", e)
                null
            }
            song?.let { rescan.rescan(it.dataPath) }
            CoverVersions.inThisProcess.onTagsSaved(id)
        }
        return SongTagWriteResult(id, problem, rescuedPath)
    }

    private companion object {
        const val TAG = "TagEditorBridge"
        const val READ_FAILED_CODE = "read-failed"
    }
}

internal fun filePictureOf(cover: CoverPicture) =
    FilePicture(cover.data, cover.mimeType, cover.pictureType, cover.description)

internal fun coverPictureOf(picture: FilePicture) =
    CoverPicture(picture.data, picture.mimeType, picture.pictureType, picture.description)
